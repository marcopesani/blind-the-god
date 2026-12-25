# Tests the locks of a release without Apple: a small local server plays App Store Connect, and a fake "xcrun" writes
# down what it was asked to do. Run it from the project folder: ruby .github/release/test_gates.rb
require "base64"
require "json"
require "open3"
require "openssl"
require "socket"
require "tmpdir"
require "uri"

ROOT = Dir.pwd
KEY = OpenSSL::PKey::EC.generate("prime256v1")
$apple = {}
$failed = 0

def scenario(name, passed, output)
  puts "#{passed ? "ok  " : "FAIL"} #{name}"
  return if passed
  puts output
  $failed += 1
end

# --- Which refs can be released

def git(*words) = system("git", "-c", "user.name=t", "-c", "user.email=t@t", *words, out: File::NULL, err: File::NULL) || raise(words.join(" "))

def check_ref(ref, sign: false, on_main: true)
  Dir.mktmpdir do |folder|
    Dir.chdir(folder) do
      git "init", "-b", "main"
      File.write("project.godot", "config/version=\"1.2.0\"\n")
      git "add", "."
      git "commit", "-m", "on main"
      git "update-ref", "refs/remotes/origin/main", "HEAD"
      git "commit", "--allow-empty", "-m", "not on main" unless on_main
      type = ref.start_with?("refs/tags/") ? "tag" : "branch"
      env = { "GITHUB_REF" => ref, "GITHUB_REF_NAME" => ref.sub(%r{refs/(tags|heads)/}, ""), "GITHUB_REF_TYPE" => type, "SIGN" => sign.to_s }
      output, status = Open3.capture2e(env, "#{ROOT}/.github/release/check_ref.sh")
      [status.success?, output]
    end
  end
end

ok, out = check_ref("refs/tags/v1.2.0")
scenario "a tag with the version of the game, on main, goes on", ok, out
ok, out = check_ref("refs/tags/v1.3.0")
scenario "a tag with another version stops", !ok && out.include?("is 1.2.0"), out
ok, out = check_ref("refs/tags/v1.2.0", on_main: false)
scenario "a tag on a commit that is not on main stops", !ok && out.include?("not on main"), out
ok, out = check_ref("refs/heads/work", sign: true)
scenario "signing from another branch stops", !ok && out.include?("can be signed"), out
ok, out = check_ref("refs/heads/work")
scenario "a build without signing goes on from any branch", ok, out

# --- The protection on GitHub

SAFE = {
  "environments/app-store" => { can_admins_bypass: false, protection_rules: [{ type: "required_reviewers" }, { type: "branch_policy" }],
    deployment_branch_policy: { protected_branches: false, custom_branch_policies: true } },
  "environments/app-store/deployment-branch-policies" => { branch_policies: [{ name: "main", type: "branch" }, { name: "v*", type: "tag" }] },
  "rules/branches/main" => [{ type: "deletion" }, { type: "non_fast_forward" }, { type: "pull_request" }],
  "rulesets" => [{ target: "tag", enforcement: "active" }],
}

def protection(changes = {}, in_repository: false)
  Dir.mktmpdir do |folder|
    SAFE.merge(changes).compact.each { |path, data| File.write("#{folder}/#{path.tr("/", "_")}", data.to_json) }
    File.write("#{folder}/gh", "#!/bin/sh\ncat \"#{folder}/$(echo \"${2#repos/a/b/}\" | tr / _)\"\n", perm: 0o755)
    env = { "PATH" => "#{folder}:#{ENV["PATH"]}", "GITHUB_REPOSITORY" => "a/b", "SECRETS_IN_REPOSITORY" => in_repository.to_s }
    output, status = Open3.capture2e(env, ".github/release/check_protection.sh")
    [status.success?, output]
  end
end

ok, out = protection
scenario "with every rule in place, the Apple secrets can be used", ok, out
ok, out = protection({}, in_repository: true)
scenario "secrets that every branch can read stop the run", !ok && out.include?("repository secrets"), out
environment = SAFE["environments/app-store"]
{
  "a missing environment" => [{ "environments/app-store" => nil }, "does not exist"],
  "an environment without a reviewer" => [{ "environments/app-store" => environment.merge(protection_rules: []) }, "no required reviewer"],
  "an environment that administrators can skip" => [{ "environments/app-store" => environment.merge(can_admins_bypass: true) }, "can skip"],
  "an environment for every branch" => [{ "environments/app-store" => environment.merge(deployment_branch_policy: nil) }, "every branch"],
  "an environment with one more branch" => [{ "environments/app-store/deployment-branch-policies" =>
    { branch_policies: SAFE["environments/app-store/deployment-branch-policies"][:branch_policies] + [{ name: "*", type: "branch" }] } }, "nothing else"],
  "a main without rules" => [{ "rules/branches/main" => [] }, "no active ruleset"],
  "version tags without rules" => [{ "rulesets" => [{ target: "tag", enforcement: "disabled" }] }, "version tags"],
}.each do |name, (changes, message)|
  ok, out = protection(changes)
  scenario "#{name} stops the run", !ok && out.include?(message), out
end

# --- What is sent to Apple

def signed?(header)
  head, claims, signature = header.delete_prefix("Bearer ").split(".")
  numbers = Base64.urlsafe_decode64(signature).unpack("a32a32").map { |part| OpenSSL::ASN1::Integer(OpenSSL::BN.new(part, 2)) }
  KEY.verify("SHA256", OpenSSL::ASN1::Sequence(numbers).to_der, "#{head}.#{claims}")
end

def answer(path, query)
  case path
  when "/v1/apps" then [{ id: "9", attributes: { bundleId: "a.b.game" } }, { id: "1", attributes: { bundleId: "a.b" } }].first($apple[:apps] || 2)
  when "/v1/builds"
    state = query["filter[app]"] == "1" && query["filter[version]"] == "7.1" && $apple[:state]
    state ? [{ attributes: { processingState: state } }] : []
  when "/v1/betaGroups"
    [{ id: "auto", attributes: { hasAccessToAllBuilds: true, isInternalGroup: !$apple[:outside] } },
      { id: "by-hand", attributes: { hasAccessToAllBuilds: false, isInternalGroup: true } }]
  when "/v1/betaGroups/auto/relationships/betaTesters" then [{}] * ($apple[:testers] || 1)
  end
end

server = TCPServer.new("127.0.0.1", 0)
Thread.new do
  loop do
    client = server.accept
    path, query = client.gets.split[1].split("?")
    headers = client.each_line.take_while { |line| line != "\r\n" }.to_h { |line| line.strip.split(": ", 2) }
    data = answer(path, URI.decode_www_form(query.to_s).to_h)
    status = signed?(headers["Authorization"].to_s) && data ? 200 : 401
    body = { data: data }.to_json
    client.write "HTTP/1.1 #{status} X\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}"
    client.close
  end
end

# Returns: success, what altool was asked to do, the output.
def send_ipa(upload:, port:, after_upload: "VALID", altool_fails_at: "nothing", **apple)
  $apple = apple
  Dir.mktmpdir do |folder|
    File.write("#{folder}/xcrun", <<~SH, perm: 0o755)
      #!/bin/sh
      echo "$2 $3" >> #{folder}/asked
      test -s "$KEY_FILE" && [ "$2" != #{altool_fails_at} ]
    SH
    File.write("#{folder}/output", "")
    env = { "PATH" => "#{folder}:#{ENV["PATH"]}", "RUNNER_TEMP" => folder, "GITHUB_OUTPUT" => "#{folder}/output", "APP_ID" => "a.b",
      "APP_STORE_CONNECT_KEY" => KEY.to_pem, "APP_STORE_CONNECT_KEY_ID" => "id", "APP_STORE_CONNECT_ISSUER_ID" => "issuer",
      "APP_STORE_CONNECT_HOST" => "http://127.0.0.1:#{port}", "UPLOAD" => upload.to_s }
    Thread.new do
      sleep 0.02 until File.exist?("#{folder}/asked") && File.read("#{folder}/asked").include?("--upload-package")
      $apple[:state] = after_upload
    rescue Errno::ENOENT
      nil
    end
    output, status = Open3.capture2e(env, ".github/release/send_ipa.sh", "game.ipa", "1.2.0", "7.1")
    asked = File.exist?("#{folder}/asked") ? File.readlines("#{folder}/asked", chomp: true) : []
    output += "the key is still on the disk" if File.exist?("#{folder}/key.p8")
    [status.success? && !output.include?("still on the disk"), asked, output]
  end
end

port = server.addr[1]
validate = "--validate-app game.ipa"
upload = "--upload-package game.ipa"
ok, asked, out = send_ipa(upload: false, port: port)
scenario "without upload, Apple only validates the file", ok && asked == [validate], out
ok, asked, out = send_ipa(upload: true, port: port)
scenario "with upload, the validated file is the one that is sent", ok && asked == [validate, upload], out
ok, asked, out = send_ipa(upload: true, port: port, state: "VALID")
scenario "a retry after a finished upload sends nothing and passes", ok && asked.empty?, out
ok, asked, out = send_ipa(upload: true, port: port, state: "PROCESSING")
scenario "a retry while Apple is still working sends nothing and fails", !ok && asked.empty? && out.include?("PROCESSING"), out
ok, asked, out = send_ipa(upload: true, port: port, state: "INVALID")
scenario "a build that Apple refused before is not sent again", !ok && asked.empty? && out.include?("refused"), out
ok, asked, out = send_ipa(upload: true, port: port, after_upload: "INVALID")
scenario "a build that Apple refuses after the upload fails the run", !ok && asked.include?(upload), out
ok, asked, out = send_ipa(upload: true, port: port, altool_fails_at: "--validate-app")
scenario "a file that Apple does not validate is not sent", !ok && asked == [validate], out
ok, asked, out = send_ipa(upload: true, port: port, testers: 2)
scenario "a second tester in an automatic group stops the upload", !ok && asked.empty? && out.include?("2 testers"), out
ok, asked, out = send_ipa(upload: true, port: port, outside: true)
scenario "an automatic group with people from outside stops the upload", !ok && asked.empty? && out.include?("outside"), out
ok, asked, out = send_ipa(upload: true, port: port, apps: 1)
scenario "an app that only starts with the same ID is not used", !ok && asked.empty? && out.include?("no app"), out

exit 1 if $failed > 0
