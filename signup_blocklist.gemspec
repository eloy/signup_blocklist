require_relative 'lib/signup_blocklist/version'

Gem::Specification.new do |spec|
  spec.name = 'signup_blocklist'
  spec.version = SignupBlocklist::VERSION
  spec.authors = ['Eloy Gomez']
  spec.summary = 'Blocks the sign ups of spam bots by their name, email or any attribute of the record'
  spec.description = 'Rules of strings, arrays or callbacks to detect the sign ups of spam bots, so the application can answer them as if they worked without saving anything.'
  spec.homepage = 'https://github.com/eloy/signup_blocklist'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.1'

  spec.files = Dir['lib/**/*.rb', 'README.md', 'LICENSE.txt']
  spec.require_paths = ['lib']
end
