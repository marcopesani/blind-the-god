# Tests the locks of a release without Apple: a small local server plays App Store Connect, and a fake "xcrun" writes
# down what it was asked to do. Run it from the project folder: ruby .github/release/test_gates.rb
require "base64"
require "fileutils"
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

ENVIRONMENT = { name: "app-store", can_admins_bypass: false, deployment_branch_policy: { protected_branches: false, custom_branch_policies: true },
  protection_rules: [{ type: "required_reviewers", reviewers: [{ type: "User", reviewer: { login: "owner" } }] }, { type: "branch_policy" }] }
REFS = [{ name: "main", type: "branch" }, { name: "v*", type: "tag" }]
CHECKS = %w[test android ios].map { |name| { context: name, integration_id: 15368 } }
MAIN = { id: 1, target: "branch", enforcement: "active", updated_at: "2026-01-01T00:00:00Z",
  conditions: { ref_name: { include: ["refs/heads/main"], exclude: [] } },
  rules: [{ type: "deletion" }, { type: "non_fast_forward" }, { type: "pull_request" },
    { type: "required_status_checks", parameters: { required_status_checks: CHECKS } }] }
TAGS = { id: 2, target: "tag", enforcement: "active", updated_at: "2026-01-01T00:00:00Z",
  conditions: { ref_name: { include: ["refs/tags/v*"], exclude: [] } }, rules: [{ type: "creation" }, { type: "update" }, { type: "deletion" }] }

# Runs the check in a copy, because the list of reviewed rulesets is part of the repository.
def protection(environment: ENVIRONMENT, refs: REFS, main: MAIN, tags: TAGS, in_repository: false, reviewed: [MAIN, TAGS])
  Dir.mktmpdir do |folder|
    release = "#{folder}/.github/release"
    FileUtils.mkdir_p(release)
    FileUtils.cp(".github/release/check_protection.sh", release)
    File.write("#{release}/rulesets.txt", reviewed.map { |ruleset| "#{ruleset[:id]} #{ruleset[:updated_at]}\n" }.join)
    rulesets = [main, tags].compact
    { "environments/app-store" => environment, "rulesets?per_page=100" => rulesets.map { |ruleset| ruleset.slice(:id) },
      "environments/app-store/deployment-branch-policies" => { total_count: refs.size, branch_policies: refs },
      **rulesets.to_h { |ruleset| ["rulesets/#{ruleset[:id]}", ruleset] } }.compact
      .each { |path, data| File.write("#{folder}/#{path.tr("/", "_")}", data.to_json) }
    File.write("#{folder}/gh", "#!/bin/sh\ncat \"#{folder}/$(echo \"${2#repos/owner/b/}\" | tr / _)\"\n", perm: 0o755)
    env = { "PATH" => "#{folder}:#{ENV["PATH"]}", "GITHUB_REPOSITORY" => "owner/b", "GITHUB_REPOSITORY_OWNER" => "owner",
      "SECRETS_IN_REPOSITORY" => in_repository.to_s }
    output, status = Open3.capture2e(env, ".github/release/check_protection.sh", chdir: folder)
    [status.success?, output]
  end
end

def covering(ruleset, include, exclude = []) = ruleset.merge(conditions: { ref_name: { include: include, exclude: exclude } })
def without(ruleset, type) = ruleset.merge(rules: ruleset[:rules].reject { |rule| rule[:type] == type })
def reviewers(*list) = ENVIRONMENT.merge(protection_rules: [{ type: "required_reviewers", reviewers: list }])
def checks(list) = without(MAIN, "required_status_checks").then { |ruleset|
  ruleset.merge(rules: ruleset[:rules] + [{ type: "required_status_checks", parameters: { required_status_checks: list } }]) }

ok, out = protection
scenario "with every rule in place, the Apple secrets can be used", ok, out
owner = { type: "User", reviewer: { login: "owner" } }
other = { type: "User", reviewer: { login: "other" } }
weak_main = "strong enough for main"
weak_tags = "strong enough for the version tags"
{
  "secrets that every branch can read" => [{ in_repository: true }, "repository secrets"],
  "a missing environment" => [{ environment: nil }, "does not exist"],
  "an environment without a reviewer" => [{ environment: ENVIRONMENT.merge(protection_rules: []) }, "only required reviewer"],
  "another reviewer" => [{ environment: reviewers(other) }, "only required reviewer"],
  "a second reviewer next to the owner" => [{ environment: reviewers(owner, other) }, "only required reviewer"],
  "a team with the name of the owner as reviewer" => [{ environment: reviewers(owner.merge(type: "Team")) }, "only required reviewer"],
  "an environment that administrators can skip" => [{ environment: ENVIRONMENT.merge(can_admins_bypass: true) }, "can skip"],
  "an environment that does not say if administrators can skip it" => [{ environment: ENVIRONMENT.except(:can_admins_bypass) }, "can skip"],
  "an environment for every branch" => [{ environment: ENVIRONMENT.merge(deployment_branch_policy: nil), refs: [] }, "not limited"],
  "an environment with one more branch" => [{ refs: REFS + [{ name: "*", type: "branch" }] }, "nothing else"],
  "a main without a ruleset" => [{ main: nil }, weak_main],
  "a ruleset for main that is off" => [{ main: MAIN.merge(enforcement: "disabled") }, weak_main],
  "a ruleset for another branch" => [{ main: covering(MAIN, ["refs/heads/other"]) }, weak_main],
  "a ruleset that leaves out main" => [{ main: covering(MAIN, ["refs/heads/main"], ["refs/heads/m*"]) }, weak_main],
  "a main without pull requests" => [{ main: without(MAIN, "pull_request") }, weak_main],
  "a main without checks" => [{ main: without(MAIN, "required_status_checks") }, weak_main],
  "a main with one check missing" => [{ main: checks(CHECKS.first(2)) }, weak_main],
  "a check with a similar name" => [{ main: checks(CHECKS.first(2) + [{ context: "ios-old", integration_id: 15368 }]) }, weak_main],
  "a check that any app can report" => [{ main: checks(CHECKS.map { |check| check.slice(:context) }) }, weak_main],
  "version tags without a ruleset" => [{ tags: nil }, weak_tags],
  "a tag ruleset without rules" => [{ tags: TAGS.merge(rules: []) }, weak_tags],
  "a tag ruleset for other tags" => [{ tags: covering(TAGS, ["refs/tags/beta*"]) }, weak_tags],
  "a tag ruleset that leaves out some version tags" => [{ tags: covering(TAGS, ["refs/tags/v*"], ["refs/tags/v9*"]) }, weak_tags],
  "version tags that everybody can create" => [{ tags: without(TAGS, "creation") }, weak_tags],
  "version tags that everybody can move" => [{ tags: without(TAGS, "update") }, weak_tags],
  "version tags that everybody can delete" => [{ tags: without(TAGS, "deletion") }, weak_tags],
  "a ruleset whose bypass list nobody has read" => [{ reviewed: [MAIN] }, "bypass the ruleset for the version tags"],
  "a ruleset that changed after the review" => [{ main: MAIN.merge(updated_at: "2026-02-02T00:00:00Z") }, "bypass the ruleset for main"],
}.each do |name, (settings, message)|
  ok, out = protection(**settings)
  scenario "#{name} stops the run", !ok && out.include?(message), out
end

# --- What is sent to Apple

def signed?(header)
  head, claims, signature = header.delete_prefix("Bearer ").split(".")
  numbers = Base64.urlsafe_decode64(signature).unpack("a32a32").map { |part| OpenSSL::ASN1::Integer(OpenSSL::BN.new(part, 2)) }
  KEY.verify("SHA256", OpenSSL::ASN1::Sequence(numbers).to_der, "#{head}.#{claims}")
end

TESTER = "Approved@example.com"

def answer(path, query)
  case path
  when "/v1/apps" then [{ id: "9", attributes: { bundleId: "a.b.game" } }, { id: "1", attributes: { bundleId: "a.b" } }].first($apple[:apps] || 2)
  when "/v1/builds"
    state = query["filter[app]"] == "1" && query["filter[version]"] == "7.1" && $apple[:state]
    state ? [{ attributes: { processingState: state } }] : []
  when "/v1/betaGroups"
    $apple[:groups] || [{ id: "auto", attributes: { hasAccessToAllBuilds: true, isInternalGroup: true } },
      { id: "by-hand", attributes: { hasAccessToAllBuilds: false, isInternalGroup: true } }]
  when "/v1/betaGroups/auto/betaTesters" then ($apple[:testers] || ["approved@example.com"]).map { |email| { attributes: { email: email }.compact } }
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
    # :broken changes the answer for the paths that end with its first part.
    body = { data: data, links: { self: path }, meta: { paging: { total: data&.size, limit: 200 } } }
    ending, change = $apple[:broken]
    body = change.call(body) if ending && path.end_with?(ending)
    body = body.to_json unless body.is_a?(String)
    client.write "HTTP/1.1 #{status} X\r\nContent-Length: #{body.bytesize}\r\nConnection: close\r\n\r\n#{body}"
    client.close
  end
end

# Returns: success, what altool was asked to do, the output.
def send_ipa(upload:, port:, after_upload: "VALID", after_validation: {}, during_upload: {}, tester: TESTER, altool_fails_at: "nothing", **apple)
  $apple = apple
  Dir.mktmpdir do |folder|
    File.write("#{folder}/xcrun", <<~SH, perm: 0o755)
      #!/bin/sh
      echo "$2 $3" >> #{folder}/asked
      sleep 0.2
      test -s "$KEY_FILE" && [ "$2" != #{altool_fails_at} ]
    SH
    File.write("#{folder}/output", "")
    env = { "PATH" => "#{folder}:#{ENV["PATH"]}", "RUNNER_TEMP" => folder, "GITHUB_OUTPUT" => "#{folder}/output", "APP_ID" => "a.b",
      "TESTFLIGHT_TESTER" => tester, "APP_STORE_CONNECT_KEY" => KEY.to_pem, "APP_STORE_CONNECT_KEY_ID" => "id", "APP_STORE_CONNECT_ISSUER_ID" => "issuer",
      "APP_STORE_CONNECT_HOST" => "http://127.0.0.1:#{port}", "UPLOAD" => upload.to_s }
    # Changes App Store Connect while altool works.
    changes = Thread.new do
      { "--validate-app" => after_validation, "--upload-package" => { state: after_upload, **during_upload } }.each do |step, change|
        sleep 0.02 until File.exist?("#{folder}/asked") && File.read("#{folder}/asked").include?(step)
        $apple.merge!(change)
      end
    end
    output, status = Open3.capture2e(env, ".github/release/send_ipa.sh", "game.ipa", "1.2.0", "7.1")
    changes.kill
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
unknown = { attributes: { isInternalGroup: true }, id: "auto" }
outside = { attributes: { hasAccessToAllBuilds: true, isInternalGroup: false }, id: "auto" }
next_page = ->(body) { body.merge(links: { self: "a", next: "b" }) }
hidden = ->(body) { body.merge(meta: { paging: { total: 9, limit: 200 } }) }
{
  "a second tester" => [{ testers: [TESTER, "other@example.com"] }, "Someone else"],
  "one other tester in the place of the approved one" => [{ testers: ["other@example.com"] }, "Someone else"],
  "a tester without an email" => [{ testers: [nil] }, "Someone else"],
  "an automatic group that looks empty" => [{ testers: [] }, "Someone else"],
  "a group that does not say if it is automatic, with another tester," => [{ groups: [unknown], testers: ["other@example.com"] }, "Someone else"],
  "an automatic group with people from outside" => [{ groups: [outside] }, "outside"],
  "no visible automatic group" => [{ groups: [] }, "No automatic group"],
  "a second page of groups" => [{ broken: ["betaGroups", next_page] }, "more pages"],
  "a second page of testers" => [{ broken: ["betaTesters", next_page] }, "more pages"],
  "a total that is higher than the list of groups" => [{ broken: ["betaGroups", hidden] }, "more pages"],
  "a total that is higher than the list of testers" => [{ broken: ["betaTesters", hidden] }, "more pages"],
  "an answer without data" => [{ broken: ["betaTesters", ->(body) { body.except(:data) }] }, "not complete"],
  "an answer without links" => [{ broken: ["betaGroups", ->(body) { body.except(:links) }] }, "not complete"],
  "an answer that is cut off" => [{ broken: ["betaTesters", ->(body) { body.to_json[0..20] }] }, "not complete"],
  "no approved tester in the settings" => [{ tester: "" }, "TESTFLIGHT_TESTER"],
}.each do |name, (settings, message)|
  ok, asked, out = send_ipa(upload: true, port: port, **settings)
  scenario "#{name} stops before anything is sent", !ok && asked.empty? && out.include?(message) && !out.include?("@example.com"), out
end
ok, asked, out = send_ipa(upload: true, port: port, after_validation: { testers: ["other@example.com"] })
scenario "a tester who changes during the validation stops the upload", !ok && asked == [validate] && out.include?("Someone else"), out
ok, asked, out = send_ipa(upload: true, port: port, during_upload: { testers: ["other@example.com"] })
scenario "a tester who changes during the upload fails the run", !ok && asked.include?(upload) && out.include?("Someone else"), out
ok, asked, out = send_ipa(upload: true, port: port, apps: 1)
scenario "an app that only starts with the same ID is not used", !ok && asked.empty? && out.include?("no app"), out

exit 1 if $failed > 0
