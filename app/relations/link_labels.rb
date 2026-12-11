# frozen_string_literal: true

module Crisantemo
  module Relations
    # ROM relation for the `link_labels` table (external link labels per language).
    class LinkLabels < Crisantemo::DB::Relation
      schema :link_labels, infer: true
    end
  end
end
