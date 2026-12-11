# frozen_string_literal: true

# Setup and assertions shared by every test.
class Hanami::Minitest::Test
  # Every test starts with empty rate-limit counters. The limiter lives in
  # memory for the whole process (browser tests share it with the app
  # server thread), so failed sign-ins in one test could otherwise lock
  # out a later one, depending on the random test order.
  def setup
    super
    Hanami.app["rate_limiter"].clear
  end

  # Asserts several attributes of an object at once.
  #
  # @example
  #   assert_attributes post, title: "Hi", fallback?: false
  def assert_attributes(object, **expected)
    expected.each do |name, value|
      actual = object.public_send(name)
      if value.nil?
        assert_nil actual, "expected #{name} to be nil"
      else
        assert_equal value, actual, "unexpected #{name}"
      end
    end
  end
end
