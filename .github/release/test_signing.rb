# Tests sign_archive.sh on a Mac, with a certificate and a profile made here and thrown away. They mean nothing to Apple.
# A fake "xcodebuild" signs a small program with the imported key, so the test proves that the key can be used without
# a password window. Run it from the project folder: ruby .github/release/test_signing.rb
require "base64"
require "json"
require "open3"
require "openssl"
require "tmpdir"

$failed = 0

def scenario(name, passed, output)
  puts "#{passed ? "ok  " : "FAIL"} #{name}"
  return if passed
  puts output
  $failed += 1
end

Identity = Struct.new(:key, :certificate) do
  def fingerprint = OpenSSL::Digest::SHA1.hexdigest(certificate.to_der).upcase
end

def identity(name)
  key = OpenSSL::PKey::RSA.new(2048)
  certificate = OpenSSL::X509::Certificate.new
  certificate.version = 2
  certificate.serial = rand(1 << 60)
  certificate.subject = certificate.issuer = OpenSSL::X509::Name.parse("/CN=Apple Distribution: #{name}/OU=TEAM")
  certificate.public_key = key.public_key
  certificate.not_before = Time.now - 60
  certificate.not_after = Time.now + 3600
  factory = OpenSSL::X509::ExtensionFactory.new(certificate, certificate)
  certificate.add_extension(factory.create_extension("keyUsage", "digitalSignature", true))
  certificate.add_extension(factory.create_extension("extendedKeyUsage", "codeSigning", true))
  certificate.sign(key, "SHA256")
  Identity.new(key, certificate)
end

def profile(signer, app: "a.b", ends: Time.now + 3600, devices: false)
  plist = <<~XML
    <?xml version="1.0" encoding="UTF-8"?>
    <plist version="1.0"><dict>
    <key>UUID</key><string>00000000-test</string>
    <key>ExpirationDate</key><date>#{ends.utc.strftime("%Y-%m-%dT%H:%M:%SZ")}</date>
    <key>DeveloperCertificates</key><array><data>#{Base64.strict_encode64(signer.certificate.to_der)}</data></array>
    #{"<key>ProvisionedDevices</key><array><string>phone</string></array>" if devices}
    <key>Entitlements</key><dict><key>application-identifier</key><string>TEAM.#{app}</string></dict>
    </dict></plist>
  XML
  OpenSSL::PKCS7.sign(signer.certificate, signer.key, plist, [], OpenSSL::PKCS7::BINARY).to_der
end

# The old encryption is the one that Keychain Access writes.
def p12(signer) = OpenSSL::PKCS12.create("secret", "test", signer.key, signer.certificate, nil, "PBE-SHA1-3DES", "PBE-SHA1-3DES", 2048, 1).to_der

FAKE_XCODEBUILD = <<~'SH'
  #!/bin/sh
  set -e
  echo "$@" > "$TEST_FOLDER/arguments"
  while [ "$1" != -exportOptionsPlist ]; do shift; done
  plutil -convert json -o "$TEST_FOLDER/options" "$2"
  cp /usr/bin/true "$TEST_FOLDER/program"
  codesign --force --sign "$(plutil -extract signingCertificate raw "$2")" "$TEST_FOLDER/program"
SH

def sign(signer, profile, password: "secret", approved: signer)
  Dir.mktmpdir do |folder|
    File.write("#{folder}/xcodebuild", FAKE_XCODEBUILD, perm: 0o755)
    File.write("#{folder}/approved", "#{approved.fingerprint}\n")
    env = { "PATH" => "#{folder}:#{ENV["PATH"]}", "TEST_FOLDER" => folder, "APPROVED_CERTIFICATES" => "#{folder}/approved",
      "APP_ID" => "a.b", "APPLE_TEAM_ID" => "TEAM", "IOS_CERTIFICATE_P12" => Base64.strict_encode64(p12(signer)),
      "IOS_CERTIFICATE_PASSWORD" => password, "IOS_PROFILE" => Base64.strict_encode64(profile) }
    output, status = Open3.capture2e(env, ".github/release/sign_archive.sh")
    arguments = File.exist?("#{folder}/arguments") && File.read("#{folder}/arguments")
    options = File.exist?("#{folder}/options") && JSON.parse(File.read("#{folder}/options"))
    [status.success?, arguments, options, output]
  end
end

def stops(name, message, *arguments, **options)
  ok, called, _, output = sign(*arguments, **options)
  scenario name, !ok && !called && output.include?(message), output
end

mine = identity("Mine")
other = identity("Other")

ok, arguments, options, output = sign(mine, profile(mine))
scenario "the approved certificate signs, without a password window", ok && options && options["signingCertificate"] == mine.fingerprint, output
scenario "Xcode gets no way to reach the Apple account", arguments && !arguments.match?(/allowProvisioning|authenticationKey/) &&
  options["signingStyle"] == "manual" && options["provisioningProfiles"] == { "a.b" => "00000000-test" }, "#{arguments}\n#{options}"
left = `security list-keychains -d user` + Dir["#{Dir.home}/Library/Developer/Xcode/UserData/Provisioning Profiles/00000000-test*"].join
scenario "nothing stays on the machine", !left.match?(/signing\.keychain|00000000/), left
stops "a certificate that is not approved stops", "not in certificates.txt", mine, profile(mine), approved: other
stops "a profile for another certificate stops", "another certificate", mine, profile(other)
stops "a profile for another app stops", "another app", mine, profile(mine, app: "a.c")
stops "a profile for test devices stops", "test devices", mine, profile(mine, devices: true)
stops "a profile that ended stops", "ended on", mine, profile(mine, ends: Time.now - 60)
stops "a wrong password stops", "does not open", mine, profile(mine), password: "wrong"

exit 1 if $failed > 0
