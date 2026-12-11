# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `sessions` table (server-side admin sessions).
    class Sessions < Crisantemo::DB::Relation
      schema :sessions, infer: true
    end
  end
end
