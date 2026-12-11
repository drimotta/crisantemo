# auto_register: false
# frozen_string_literal: true

require "io/console"

module Crisantemo
  module Auth
    # Command-line user administration: creating the first admin and
    # resetting passwords (there are no password-reset emails).
    #
    # Passwords are read without echo when the input is a terminal, and are
    # never printed. Used by lib/tasks/users.rake.
    class Console
      # @param input [IO] where passwords are read from
      # @param output [IO] where prompts and results are written
      def initialize(input: $stdin, output: $stdout, users: Hanami.app["auth.users"])
        @input = input
        @output = output
        @users = users
      end

      # @return [Boolean] whether the user was created
      def create_user(name:, email:)
        password = ask_password or return false

        report(@users.create(display_name: name, email:, password:), "Created #{email}.")
      end

      # @return [Boolean] whether the password was replaced
      def reset_password(email:)
        password = ask_password or return false

        report(@users.reset_password(email:, password:), "Password reset for #{email}; their sessions ended.")
      end

      private

      def ask_password
        first = read_secret("Password: ")
        second = read_secret("Repeat password: ")
        return first if first == second

        @output.puts "Passwords do not match."
        nil
      end

      def read_secret(prompt)
        @output.print prompt
        line = @input.respond_to?(:noecho) && @input.tty? ? @input.noecho(&:gets) : @input.gets
        @output.puts
        line.to_s.chomp
      end

      def report(result, success_message)
        if result.success?
          @output.puts success_message
          true
        else
          result.failure.each { |field, messages| @output.puts "#{field} #{Array(messages).join(", ")}" }
          false
        end
      end
    end
  end
end
