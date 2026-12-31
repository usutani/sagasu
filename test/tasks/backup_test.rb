require "test_helper"
require "rake"

class BackupTest < ActiveSupport::TestCase
  self.use_transactional_tests = false # SQLite can't VACUUM inside a transaction.

  test "writes a complete copy" do
    Rails.application.load_tasks unless Rake::Task.task_defined?("sagasu:backup")
    output, = capture_io { Rake::Task["sagasu:backup"].execute }
    path = output.strip

    copied = SQLite3::Database.new(path, readonly: true) { |database| break database.get_first_value("SELECT COUNT(*) FROM users") }
    assert_equal User.count, copied
  ensure
    File.delete(path) if path.present? && File.exist?(path)
  end
end
