json.extract! creator, :id, :kind, :name, :reading, :occupation, :note
json.names creator.names, :id, :name, :reading, :started_on, :ended_on, :note
json.periods creator.periods, :id, :started_on, :ended_on, :ending, :note
json.memberships creator.listed_memberships do |membership|
  json.extract! membership, :id, :member_id, :role, :started_on, :ended_on
  json.member_name membership.member.name
end
json.affiliations creator.listed_affiliations do |affiliation|
  json.extract! affiliation, :id, :group_id, :role, :started_on, :ended_on
  json.group_name affiliation.group.name
end
json.links creator.links, :id, :url, :label
json.editor creator.editor&.name
json.extract! creator, :edited_via, :created_at, :updated_at
json.url creator_url(creator)
