module WorksHelper
  # "2024年5月 文庫版 発売"
  def release_text(release)
    [ partial_date(release.released_on), release_name(release) ].compact_blank.join(" ")
  end

  def release_name(release)
    [ release.label, (t(release.release_type, scope: "work.release_types") if release.release_type) ].compact.join(" ")
  end
end
