# Reads the state of the app in App Store Connect. It changes nothing there.
#
#   app_store.rb check VERSION BUILD    before an upload: is the number free, and who gets the build
#   app_store.rb audience VERSION BUILD the second question again, just before the upload
#   app_store.rb confirm VERSION BUILD  after an upload: did Apple accept the build, and is the audience the same
#
# What is unclear in an answer counts as a reason to stop. Nothing here prints who a tester is.
# Needs APP_ID, TESTFLIGHT_TESTER (the email of the only person who may get a build),
# APP_STORE_CONNECT_KEY_ID, APP_STORE_CONNECT_ISSUER_ID and KEY_FILE.
require "base64"
require "json"
require "net/http"
require "openssl"

HOST = ENV.fetch("APP_STORE_CONNECT_HOST", "https://api.appstoreconnect.apple.com")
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

# The whole list at PATH. A list with a second page or a missing part is an error, so nothing in it goes unseen.
def list(path, query = {})
  uri = URI("#{HOST}/v1/#{path}")
  uri.query = URI.encode_www_form(query.merge("limit" => 200))
  answer = Net::HTTP.get_response(uri, "Authorization" => "Bearer #{token}")
  fail_with "App Store Connect answered #{answer.code} for #{path}" unless answer.is_a?(Net::HTTPSuccess)
  page = JSON.parse(answer.body)
  data, links = page.values_at("data", "links")
  fail_with "The answer for #{path} is not complete" unless data.is_a?(Array) && links.is_a?(Hash) && links["self"]
  total = page.dig("meta", "paging", "total") || data.size
  fail_with "The answer for #{path} has more pages than this check reads" if links["next"] || total != data.size
  data
rescue JSON::ParserError
  fail_with "The answer for #{path} is not complete"
end

def find_app
  apps = list("apps", "filter[bundleId]" => ENV.fetch("APP_ID"))
  # The filter also finds longer IDs that start the same.
  apps.find { |app| app["attributes"]["bundleId"] == ENV.fetch("APP_ID") } ||
    fail_with("App Store Connect has no app with the ID #{ENV.fetch("APP_ID")}")
end

# All the states in Apple's documentation of Build.Attributes.
STATES = %w[PROCESSING FAILED INVALID VALID]

# Nil only when Apple's complete answer has no build at all: then the number is free.
def state_of(app, version, number)
  builds = list("builds", "filter[app]" => app["id"], "filter[version]" => number, "filter[preReleaseVersion.version]" => version)
  return if builds.empty?
  fail_with "Apple shows #{builds.size} builds with this number" if builds.size > 1
  found, state = builds.first["attributes"].to_h.values_at("version", "processingState")
  fail_with "Apple's answer about this build is not clear" unless found == number && STATES.include?(state)
  state
end

def only_approved_tester?(group)
  emails = list("betaGroups/#{group["id"]}/betaTesters").map { |tester| tester.dig("attributes", "email").to_s.downcase }
  emails == [ENV.fetch("TESTFLIGHT_TESTER").strip.downcase]
end

# A build reaches these groups as soon as Apple has processed it. A group that does not say so counts as one of them.
def check_audience(app)
  automatic = list("betaGroups", "filter[app]" => app["id"]).reject { |group| group.dig("attributes", "hasAccessToAllBuilds") == false }
  fail_with "No automatic group is visible, so nobody knows who gets the build" if automatic.empty?
  fail_with "A group with people from outside gets every build" unless automatic.all? { |group| group.dig("attributes", "isInternalGroup") == true }
  fail_with "Someone else than the approved tester would get this build" unless automatic.all? { |group| only_approved_tester?(group) }
  puts "Automatic groups: #{automatic.size}, each with only the approved tester"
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
when "audience"
  check_audience(app)
when "confirm"
  check_audience(app)
  fail_with "The build is not ready (#{state || "not there"})" unless state == "VALID"
else
  fail_with "Unknown command: #{command}"
end
