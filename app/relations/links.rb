# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `links` table (sidebar and footer links).
    class Links < Crisantemo::DB::Relation
      schema :links, infer: true
    end
  end
end
