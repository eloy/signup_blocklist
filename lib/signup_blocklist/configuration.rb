module SignupBlocklist
  # Rules of the blocklist, see SignupBlocklist.configure
  class Configuration
    attr_reader :name_rules, :email_rules, :record_rules

    def initialize
      @name_rules = []
      @email_rules = []
      @record_rules = []
    end

    # Strings, arrays of strings or callbacks that get the normalized name
    def block_names(*rules)
      @name_rules.concat check_rules(rules, strings: true)
    end

    # Strings, arrays of strings or callbacks that get the normalized email
    def block_emails(*rules)
      @email_rules.concat check_rules(rules, strings: true)
    end

    # Callbacks that get the whole record, to combine attributes or check any of them
    def block_record(*rules)
      @record_rules.concat check_rules(rules, strings: false)
    end


    private

    def check_rules(rules, strings:)
      rules = rules.flatten
      rules.each do |rule|
        next if rule.respond_to?(:call) || (strings && rule.is_a?(String))

        expected = strings ? 'a string or a callback' : 'a callback'
        raise ArgumentError, "Invalid sign up blocklist rule, it must be #{expected}: #{rule.inspect}"
      end
      rules
    end
  end
end
