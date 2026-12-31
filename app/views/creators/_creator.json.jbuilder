json.extract! creator, :id, :kind, :name, :reading, :occupation, :note
json.names creator.names, :id, :name, :reading, :started_on, :ended_on, :note
json.periods creator.periods, :id, :started_on, :ended_on, :ending, :note
json.links creator.links, :id, :url, :label
json.editor creator.editor&.name
json.extract! creator, :edited_via, :created_at, :updated_at
json.url creator_url(creator)
