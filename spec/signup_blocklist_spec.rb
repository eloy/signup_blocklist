RSpec.describe SignupBlocklist do
  User = Struct.new(:name, :email, :location, keyword_init: true)

  def blocked?(name: 'Ana', email: 'ana@example.com', location: 'Murcia')
    SignupBlocklist.blocked?(User.new(name: name, email: email, location: location))
  end


  it 'blocks nothing without rules' do
    expect(blocked?).to be false
  end


  describe 'names' do
    it 'blocks the strings and arrays, ignoring the case and the extra spaces' do
      SignupBlocklist.configure do |config|
        config.block_names 'Robot Uno'
        config.block_names ['Otro bot', 'Spammer']
      end
      expect(blocked?(name: " robot \t  UNO ")).to be true
      expect(blocked?(name: 'otro BOT')).to be true
      expect(blocked?(name: 'Spammer')).to be true
      expect(blocked?(name: 'Robot')).to be false
    end


    it 'blocks with callbacks, that get the name normalized' do
      received = nil
      SignupBlocklist.configure { |config| config.block_names ->(name) { received = name; name.start_with?('xyz') } }
      expect(blocked?(name: '  XYZ  Bot')).to be true
      expect(received).to eq 'xyz bot'
      expect(blocked?(name: 'Ana xyz')).to be false
    end


    it 'does not call the callbacks with blank names' do
      SignupBlocklist.configure { |config| config.block_names ->(_name) { raise 'called' } }
      expect(blocked?(name: ' ')).to be false
      expect(blocked?(name: nil)).to be false
    end
  end


  describe 'emails' do
    it 'blocks the strings and the callbacks' do
      SignupBlocklist.configure { |config| config.block_emails 'bot@example.com', ->(email) { email.end_with?('@spam.com') } }
      expect(blocked?(email: 'BOT@example.com')).to be true
      expect(blocked?(email: 'otro@spam.com')).to be true
      expect(blocked?(email: 'ana@example.com')).to be false
    end
  end


  describe 'records' do
    it 'blocks with callbacks that get the whole record' do
      received = nil
      SignupBlocklist.configure { |config| config.block_record ->(user) { received = user; user.name == user.location } }
      expect(blocked?(name: 'Murcia', location: 'Murcia')).to be true
      expect(received).to eq User.new(name: 'Murcia', email: 'ana@example.com', location: 'Murcia')
      expect(blocked?(name: 'Ana', location: 'Murcia')).to be false
    end


    it 'only accepts callbacks' do
      expect { SignupBlocklist.configure { |config| config.block_record 'Ana' } }.to raise_error(ArgumentError, /must be a callback/)
    end
  end


  it 'checks the records without name or email with the record rules' do
    SignupBlocklist.configure { |config| config.block_names 'Ana'; config.block_record ->(record) { record.is_a?(Integer) } }
    expect(SignupBlocklist.blocked?(7)).to be true
  end


  it 'rejects names or emails that are not strings or callbacks' do
    expect { SignupBlocklist.configure { |config| config.block_names(/bot/) } }.to raise_error(ArgumentError, /must be a string or a callback/)
    expect { SignupBlocklist.configure { |config| config.block_emails 7 } }.to raise_error(ArgumentError, /must be a string or a callback/)
  end


  it 'replaces the rules when configured again' do
    SignupBlocklist.configure { |config| config.block_names 'Ana' }
    SignupBlocklist.configure { |config| config.block_names 'Robot' }
    expect(SignupBlocklist.configuration.name_rules).to eq ['Robot']
    expect(blocked?(name: 'Ana')).to be false
  end
end
