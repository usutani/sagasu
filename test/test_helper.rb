ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    def create_actor
      Creator.create!(occupation: "俳優",
        names_attributes: [
          { name: "水瀬 はな", reading: "ミナセ ハナ", started_on: "2008-04", ended_on: "2015-03" },
          { name: "水瀬 華子", reading: "みなせ はなこ", started_on: "2015-04" } ],
        periods_attributes: [
          { started_on: "2008-04", ended_on: "2017-12", ending: "hiatus" },
          { started_on: "2021-06" } ])
    end

    def create_work(title, released_on, *creators)
      Work.create!(title: title, kind: "film", releases_attributes: [ { released_on: released_on } ],
        credits_attributes: creators.map { |creator| { creator_id: creator.id, role: "出演" } })
    end
  end
end

class ActionDispatch::IntegrationTest
  def sign_in_as(name)
    post session_path, params: { email_address: users(name).email_address, password: "password" }
    assert_redirected_to root_path
  end

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end
end
