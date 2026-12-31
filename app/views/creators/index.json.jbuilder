json.creators @creators do |creator|
  json.partial! "creators/creator", creator: creator
  json.works_count @works_counts.fetch(creator.id, 0)
end
json.next_page @next_page
