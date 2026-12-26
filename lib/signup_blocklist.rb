require_relative 'signup_blocklist/version'
require_relative 'signup_blocklist/configuration'

# Detects the sign ups of spam bots by their name, their email or any attribute of the record, so
# the application can answer them as if they worked without saving anything.
#
#   SignupBlocklist.configure do |config|
#     config.block_names 'Robot Uno'
#     config.block_names ['Otro bot', 'Spammer']
#     config.block_names ->(name) { name.start_with?('xyz') }
#     config.block_emails ->(email) { email.end_with?('@spam.com') }
#     config.block_record ->(user) { user.name == user.location }
#   end
#
#   SignupBlocklist.blocked?(user) # => true or false
#
# Strings and arrays block the whole value, ignoring the case and the extra spaces. The callbacks
# of names and emails get the value normalized the same way, and are not called with blank values.
module SignupBlocklist
  # Replaces the rules, so it can run again (e.g. on every reload of the code in development)
  def self.configure
    @configuration = Configuration.new
    yield configuration
  end

  def self.configuration
    @configuration ||= Configuration.new
  end

  # True when the name, the email or the whole record match any rule. The record only needs to
  # respond to the attributes that are checked: name and email.
  def self.blocked?(record)
    config = configuration
    return true if matches?(config.name_rules, attribute(record, :name))
    return true if matches?(config.email_rules, attribute(record, :email))

    config.record_rules.any? { |rule| rule.call(record) }
  end

  def self.normalize(value)
    value.to_s.gsub(/[[:space:]]+/, ' ').strip.downcase
  end

  def self.matches?(rules, value)
    value = normalize(value)
    return false if value.empty?

    rules.any? { |rule| rule.respond_to?(:call) ? rule.call(value) : normalize(rule) == value }
  end

  def self.attribute(record, name)
    record.public_send(name) if record.respond_to?(name)
  end

  private_class_method :matches?, :attribute
end
