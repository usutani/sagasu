# Keeps a folded copy of the searchable words, so that spacing, width, case and kana type don't matter.
module Searchable
  extend ActiveSupport::Concern

  included do
    before_save { self.search_text = searchable_words.compact_blank.map { Searchable.fold(_1) }.uniq.join("\n") }

    scope :matching, ->(query) do
      where "#{table_name}.search_text LIKE ? ESCAPE '\\'", "%#{sanitize_sql_like(Searchable.fold(query))}%"
    end
  end

  class_methods do
    # Records where one of the words is a whole name or reading, not just part of one.
    def with_word(words)
      patterns = words.compact_blank.map { |word| "%\n#{sanitize_sql_like(Searchable.fold(word))}\n%" }.uniq

      patterns.map { |pattern| where("char(10) || #{table_name}.search_text || char(10) LIKE ? ESCAPE '\\'", pattern) }.reduce(:or) || none
    end
  end

  def self.fold(text)
    hiragana(text.unicode_normalize(:nfkc).downcase.gsub(/[[:space:]・]/, ""))
  end

  def self.hiragana(text)
    text.tr("ァ-ヶ", "ぁ-ゖ")
  end
end
