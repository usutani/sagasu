namespace :sagasu do
  desc "Copy the database to storage/backups, safely even while the app is running"
  task backup: :environment do
    path = Rails.root.join("storage/backups/#{Rails.env}-#{Time.current.strftime("%Y%m%d-%H%M%S")}.sqlite3")
    path.dirname.mkpath

    connection = ActiveRecord::Base.connection
    connection.execute "VACUUM INTO #{connection.quote(path.to_s)}"
    path.chmod 0600

    result = SQLite3::Database.new(path.to_s, readonly: true) { |database| break database.get_first_value("PRAGMA integrity_check") }
    abort "控えが壊れています: #{path} (#{result})" unless result == "ok"

    puts path
  end
end
