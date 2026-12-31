# Folds a duplicate into this record and moves it to the trash. What this record already says wins.
module Mergeable
  extend ActiveSupport::Concern

  def absorb(other)
    transaction do
      take_ties_of other
      copy_links_of other
      reload

      fill_in_from other
      self.note = [ note, other.note ].compact_blank.uniq.join("\n\n").presence
      save!
      other.trash
    end
  end

  private
    def copy_links_of(other)
      (other.links.to_a.uniq(&:url)).each do |link|
        links.create!(url: link.url, label: link.label) unless links.exists?(url: link.url)
      end
    end
end
