json.partial! "creators/creator", creator: @creator
json.works @creator.works.newest_first.includes(:credits) do |work|
  json.extract! work, :id, :title, :kind, :released_on
  json.roles work.credits.select { |credit| credit.creator_id == @creator.id }.filter_map(&:role)
  json.url work_url(work)
end
