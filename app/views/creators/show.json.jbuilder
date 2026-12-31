json.partial! "creators/creator", creator: @creator
json.works @creator.works.kept.newest_first.includes(:releases, :credits) do |work|
  json.extract! work, :id, :title, :kind, :released_on
  json.releases work.releases, :id, :released_on, :release_type, :label
  json.roles work.credits.select { |credit| credit.creator_id == @creator.id }.filter_map(&:role)
  json.url work_url(work)
end
