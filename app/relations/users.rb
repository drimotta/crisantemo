# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `users` table (admin users).
    class Users < Crisantemo::DB::Relation
      schema :users, infer: true
    end
  end
end
