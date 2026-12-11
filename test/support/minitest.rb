# frozen_string_literal: true

# Assertions shared by every test.
class Hanami::Minitest::Test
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
