# Reads the state of the app in App Store Connect. It changes nothing there.
#
#   app_store.rb check VERSION BUILD    before an upload: is the number free, and who gets the build
#   app_store.rb confirm VERSION BUILD  after an upload: did Apple accept the build
#
# Needs APP_ID, APP_STORE_CONNECT_KEY_ID, APP_STORE_CONNECT_ISSUER_ID and KEY_FILE.
require "base64"
require "json"
require "net/http"
require "openssl"

HOST = ENV.fetch("APP_STORE_CONNECT_HOST", "https://api.appstoreconnect.apple.com")
# The person who approved the uploads is the only tester. More testers need a new decision.
MOST_TESTERS = 1

def fail_with(message)
  puts "::error::#{message}"
  exit 1
end

def base64(text) = Base64.urlsafe_encode64(text, padding: false)

# Apple's documentation: "Generating tokens for API requests".
def token
  now = Time.now.to_i
  header = { alg: "ES256", kid: ENV.fetch("APP_STORE_CONNECT_KEY_ID"), typ: "JWT" }
  claims = { iss: ENV.fetch("APP_STORE_CONNECT_ISSUER_ID"), iat: now, exp: now + 600, aud: "appstoreconnect-v1" }
  content = [header, claims].map { |part| base64(part.to_json) }.join(".")
  key = OpenSSL::PKey.read(File.read(ENV.fetch("KEY_FILE")))
  signature = OpenSSL::ASN1.decode(key.sign("SHA256", content)).value
  "#{content}.#{base64(signature.map { |number| number.value.to_s(2).rjust(32, "\0") }.join)}"
end

def get(path, query = {})
  uri = URI("#{HOST}/v1/#{path}")
  uri.query = URI.encode_www_form(query)
  answer = Net::HTTP.get_response(uri, "Authorization" => "Bearer #{token}")
  return JSON.parse(answer.body) if answer.is_a?(Net::HTTPSuccess)
  fail_with "App Store Connect answered #{answer.code} for #{path}"
end

def find_app
  apps = get("apps", "filter[bundleId]" => ENV.fetch("APP_ID"))["data"]
  # The filter also finds longer IDs that start the same.
  apps.find { |app| app["attributes"]["bundleId"] == ENV.fetch("APP_ID") } ||
    fail_with("App Store Connect has no app with the ID #{ENV.fetch("APP_ID")}")
end

def state_of(app, version, number)
  builds = get("builds", "filter[app]" => app["id"], "filter[version]" => number,
    "filter[preReleaseVersion.version]" => version)["data"]
  builds.first&.dig("attributes", "processingState")
end

def testers_of(group)
  get("betaGroups/#{group["id"]}/relationships/betaTesters", "limit" => 200)["data"].size
end

# A build reaches these groups as soon as Apple has processed it.
def check_audience(app)
  groups = get("betaGroups", "filter[app]" => app["id"], "limit" => 200)["data"]
  automatic = groups.select { |group| group["attributes"]["hasAccessToAllBuilds"] }
  fail_with "A group with people from outside gets every build" unless automatic.all? { |group| group["attributes"]["isInternalGroup"] }
  testers = automatic.sum { |group| testers_of(group) }
  puts "Groups that get every build: #{automatic.size}, testers in them: #{testers}"
  fail_with "#{testers} testers would get this build, and only #{MOST_TESTERS} is approved" if testers > MOST_TESTERS
end

command, version, number = ARGV
app = find_app
state = state_of(app, version, number)
puts "#{version} (#{number}) in App Store Connect: #{state || "not there"}"

case command
when "check"
  fail_with "Apple refused this build before (#{state}). Make a new one" if %w[FAILED INVALID].include?(state)
  check_audience(app)
  File.write(ENV.fetch("GITHUB_OUTPUT"), "uploaded=#{!state.nil?}\n", mode: "a")
when "confirm"
  fail_with "The build is not ready (#{state || "not there"})" unless state == "VALID"
else
  fail_with "Unknown command: #{command}"
end
