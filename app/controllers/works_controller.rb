class WorksController < ApplicationController
  include Paginated, DuplicateChecked

  allow_access_tokens
  allow_query :q, :kind, :year, :order, :page, only: :index

  before_action :set_work, only: %i[ show edit update destroy ]

  def index
    works = params[:order] == "oldest" ? Work.kept.oldest_first : Work.kept.newest_first
    works = works.search(params[:q]) if params[:q].present?
    works = works.where(kind: params[:kind]) if params[:kind].present?
    works = works.released_in(params[:year]) if params[:year].present?

    @works = paginate(works.includes(:releases, :links, :editor, credits: [ :name, creator: :names ]))
  end

  def show
  end

  def new
    @work = Work.new(kind: "film")
    @work.releases.build
    @work.credits.build(creator: Creator.kept.find_by(id: params[:creator_id]))
    @work.links.build
  end

  def create
    @work = Work.new(work_params)

    if @work.valid? && @similar = similar_to(@work)
      render_similar
    elsif @work.save
      respond_to do |format|
        format.html { redirect_to @work, notice: "作品を登録しました" }
        format.json { @work.reload; render :show, status: :created, location: @work }
      end
    else
      render_invalid :new
    end
  end

  def edit
  end

  def update
    if @work.update(work_params)
      respond_to do |format|
        format.html { redirect_to @work, notice: "作品を更新しました" }
        format.json { @work.reload; render :show }
      end
    else
      render_invalid :edit
    end
  end

  def destroy
    @work.trash

    respond_to do |format|
      format.html { redirect_to root_path, notice: "作品をごみ箱に移しました" }
      format.json { head :no_content }
    end
  end

  private
    def set_work
      @work = Work.kept.includes(credits: [ :name, creator: :names ]).find(params[:id])
    end

    def work_params
      expect_strictly(:work, [ :title, :reading, :kind, :note,
        releases_attributes: [ [ :id, :released_on, :release_type, :label, :_destroy ] ],
        credits_attributes: [ [ :id, :creator_id, :name_id, :role, :_destroy ] ],
        links_attributes: [ [ :id, :url, :label, :_destroy ] ] ], besides: [ :allow_similar ])
    end

    def render_invalid(template)
      respond_to do |format|
        format.html { render template, status: :unprocessable_entity }
        format.json { render_json_error @work.errors.full_messages, :unprocessable_entity }
      end
    end
end
