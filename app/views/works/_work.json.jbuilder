json.extract! work, :id, :title, :reading, :kind, :released_on, :note
json.releases work.releases, :id, :released_on, :release_type, :label
json.credits work.listed_credits do |credit|
  json.extract! credit, :id, :creator_id, :name_id, :role
  json.credited_name credit.credited_name.name
  json.creator_name credit.creator.name
end
json.links work.links, :id, :url, :label
json.editor work.editor&.name
json.extract! work, :edited_via, :created_at, :updated_at
json.url work_url(work)
