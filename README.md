# signup_blocklist

Detects the sign ups of spam bots by their name, their email or any attribute of the record.

Many bots sign up again and again with the same name or with emails of the same domain. Rejecting
them with an error tells the bot that it was detected, so it changes its data and tries again. With
`signup_blocklist` the application can answer these sign ups exactly like a valid one, without saving
anything and without sending any email: the bot thinks that it succeeded.

The gem only decides whether a sign up is blocked. How to answer it is up to the application (see
[Usage](#usage)).

- Rules of strings, arrays of strings or callbacks.
- Rules for the name, the email or the whole record.
- No dependencies: it works with Rails, with any other framework or with plain Ruby objects.

## Requirements

Ruby 3.1 or newer.

## Installation

Add the gem to the `Gemfile` of the application:

```ruby
gem 'signup_blocklist'
```

And run:

```
bundle install
```

## Configuration

Configure the rules with `SignupBlocklist.configure`. In a Rails application, in an initializer:

```ruby
# config/initializers/signup_blocklist.rb
SignupBlocklist.configure do |config|
  config.block_names 'Robot Uno'
  config.block_names ['Otro bot', 'Spammer']
  config.block_names ->(name) { name.start_with?('xyz') }
  config.block_emails ->(email) { email.end_with?('@spam.com') }
  config.block_record ->(user) { user.name == user.location }
end
```

A sign up is blocked when any rule matches.

### `block_names(*rules)`

Blocks the sign ups by the name of the record (its `name` attribute). Each rule can be:

- **A string**: blocks that name. It must be the whole name, ignoring the case and the extra spaces:
  `'Robot Uno'` blocks `"robot uno"` and `"  ROBOT   Uno "`, but not `"Robot Uno 2"`.
- **An array of strings**: blocks each of them, like several string rules.
- **A callback** (a lambda, a proc or any object that responds to `call`): it gets the normalized name
  and returns true to block it.

```ruby
config.block_names 'Robot Uno'
config.block_names ['Otro bot', 'Spammer']
config.block_names ->(name) { name.start_with?('xyz') }
config.block_names ->(name) { name.match?(/\A[a-z]{20,}\z/) }
```

Several rules can be passed in the same call, and the method can be called many times: the rules are
added to the previous ones.

```ruby
config.block_names 'Robot Uno', ['Otro bot', 'Spammer'], ->(name) { name.start_with?('xyz') }
```

### `block_emails(*rules)`

Blocks the sign ups by the email of the record (its `email` attribute). It accepts the same rules as
`block_names`: strings, arrays of strings and callbacks.

```ruby
config.block_emails 'bot@example.com'
config.block_emails ['spam@example.com', 'robot@example.com']
config.block_emails ->(email) { email.end_with?('@spam.com', '@spam.net') }
```

### `block_record(*rules)`

Blocks the sign ups with callbacks that get the whole record, to check any attribute or to combine
several of them. It only accepts callbacks.

```ruby
config.block_record ->(user) { user.name == user.location }
config.block_record ->(user) { user.name.to_s.length > 100 }
```

The record is not normalized: the callbacks get it as it is, with the values of its attributes as they
were sent.

### Normalization

The names and emails are normalized before checking the rules of `block_names` and `block_emails`:

- They are converted to strings (`nil` becomes an empty string).
- Every sequence of whitespace characters (spaces, tabs, new lines, including Unicode spaces) becomes a
  single space, and the spaces at the beginning and the end are removed.
- They are converted to lowercase.

The strings of the rules are normalized the same way, so the case and the spaces of the rules do not
matter either. The callbacks get the normalized value, so they do not need to deal with the case or the
spaces:

```ruby
config.block_names ->(name) { name.start_with?('xyz') }
# blocks "XYZ bot", " xyz  bot" and "Xyzzy"
```

When the normalized name or email is empty, its rules are not checked and its callbacks are not
called. The rules of `block_record` are always checked.

### Invalid rules

The rules are checked when they are added. A rule of `block_names` or `block_emails` that is not a
string or a callback, or a rule of `block_record` that is not a callback, raises an `ArgumentError`. In
a Rails application, the error is raised when the application boots.

```ruby
config.block_names(/bot/)
# => ArgumentError: Invalid sign up blocklist rule, it must be a string or a callback: /bot/
```

To use a regular expression, wrap it in a callback:

```ruby
config.block_names ->(name) { name.match?(/bot\d+/) }
```

### Configuring again

Each call to `SignupBlocklist.configure` replaces every rule with the ones of its block. It can run
several times, for example when Rails reloads the code in development, without duplicating the rules.

The configuration is read when the application boots, so changing it needs a restart of the
application.

## Usage

Call `SignupBlocklist.blocked?` with the record of the sign up before saving it:

```ruby
SignupBlocklist.blocked?(user) # => true or false
```

The record can be any object. It only needs to respond to the attributes that are checked: `name` for
the rules of `block_names` and `email` for the rules of `block_emails`. When it does not respond to
one of them, that attribute is considered blank.

When the sign up is blocked, answer like a valid sign up without saving the record. It is a good idea
to validate the record first: when the data is invalid, a normal sign up would show the errors, so the
blocked one should do the same.

### With Devise

Override the `create` action of the registrations controller:

```ruby
# app/controllers/users/registrations_controller.rb
class Users::RegistrationsController < Devise::RegistrationsController
  def create
    build_resource(sign_up_params)
    return super unless SignupBlocklist.blocked?(resource) && resource.valid?

    Rails.logger.info "Blocked sign up ignored: #{resource.email.inspect} from #{request.remote_ip}"
    set_flash_message! :notice, :signed_up_but_unconfirmed
    redirect_to after_inactive_sign_up_path_for(resource), status: Devise.responder.redirect_status
  end
end
```

```ruby
# config/routes.rb
devise_for :users, controllers: {registrations: 'users/registrations'}
```

This example answers like the sign up of a user that must confirm the email (Devise `:confirmable`).
Without `:confirmable`, a valid sign up signs the user in, so adapt the response to what the bot would
get in your application.

### In an API

```ruby
class Api::AccountsController < ApplicationController
  def create
    user = User.new(user_params)
    if SignupBlocklist.blocked?(user) && user.valid?
      # The response of a valid sign up, with an id that does not exist
      user.id = SecureRandom.uuid
      render json: user
    elsif user.save
      render json: user
    else
      render json: {errors: user.errors}, status: :unprocessable_content
    end
  end
end
```

## Testing your application

In the tests of the application, replace the configuration with the rules of each test. With RSpec:

```ruby
before do
  config = SignupBlocklist::Configuration.new
  config.block_names 'Robot Uno'
  allow(SignupBlocklist).to receive(:configuration).and_return(config)
end
```

Or configure the rules directly, and remove them after each test:

```ruby
before { SignupBlocklist.configure { |config| config.block_names 'Robot Uno' } }
after { SignupBlocklist.configure { |_config| } }
```

## API

| Method | Description |
|---|---|
| `SignupBlocklist.configure { \|config\| ... }` | Replaces the rules with the ones added in the block. |
| `SignupBlocklist.configuration` | The current `SignupBlocklist::Configuration`. |
| `SignupBlocklist.blocked?(record)` | True when the name, the email or the whole record match any rule. |
| `SignupBlocklist.normalize(value)` | The value as it is compared: a string in lowercase, without extra spaces. |
| `Configuration#block_names(*rules)` | Adds rules for the name: strings, arrays of strings or callbacks. |
| `Configuration#block_emails(*rules)` | Adds rules for the email: strings, arrays of strings or callbacks. |
| `Configuration#block_record(*rules)` | Adds callbacks that get the whole record. |
| `Configuration#name_rules`, `#email_rules`, `#record_rules` | The rules added. |

## Development

Install the dependencies and run the tests:

```
bundle install
bundle exec rspec
```

## License

The gem is available as open source under the terms of the [MIT License](LICENSE.txt).
