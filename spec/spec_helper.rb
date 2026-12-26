require 'signup_blocklist'

RSpec.configure do |config|
  config.expect_with(:rspec) { |c| c.syntax = :expect }
  config.disable_monkey_patching!
  config.order = :random

  # Every example starts without rules
  config.before { SignupBlocklist.configure { |_config| } }
end
