class CreatorsController < ApplicationController
  include Paginated, DuplicateChecked

  allow_access_tokens
  allow_query :q, :kind, :page, only: :index

  before_action :set_creator, only: %i[ show edit update destroy ]

  def index
    creators = Creator.kept.alphabetically
    creators = creators.matching(params[:q]) if params[:q].present?
    creators = creators.where(kind: params[:kind]) if params[:kind].present?

    @creators = paginate(creators.includes(:names, :periods, :links, :editor, memberships: :member, affiliations: :group))
    @works_counts = Credit.where(creator: @creators, work: Work.kept).group(:creator_id).distinct.count(:work_id)
  end

  def show
    @chronicle = @creator.chronicle(order: params[:order])
  end

  def new
    @creator = Creator.new
    @creator.names.build
    @creator.periods.build
    @creator.links.build
  end

  def create
    @creator = Creator.new(creator_params)

    if @creator.valid? && @similar = similar_to(@creator)
      render_similar
    elsif @creator.save
      respond_to do |format|
        format.html { redirect_to @creator, notice: "表現者を登録しました" }
        format.json { @creator.reload; render :show, status: :created, location: @creator }
      end
    else
      render_invalid :new
    end
  end

  def edit
  end

  def update
    if @creator.update(creator_params)
      respond_to do |format|
        format.html { redirect_to @creator, notice: "表現者を更新しました" }
        format.json { @creator.reload; render :show }
      end
    else
      render_invalid :edit
    end
  end

  def destroy
    @creator.trash

    respond_to do |format|
      format.html { redirect_to creators_path, notice: "表現者をごみ箱に移しました" }
      format.json { head :no_content }
    end
  end

  private
    def set_creator
      @creator = Creator.kept.includes(memberships: { member: :names }, affiliations: { group: :names }).find(params[:id])
    end

    def creator_params
      expect_strictly(:creator, [ :kind, :occupation, :note,
        names_attributes: [ [ :id, :name, :reading, :started_on, :ended_on, :note, :_destroy ] ],
        periods_attributes: [ [ :id, :started_on, :ended_on, :ending, :note, :_destroy ] ],
        memberships_attributes: [ [ :id, :member_id, :role, :started_on, :ended_on, :_destroy ] ],
        links_attributes: [ [ :id, :url, :label, :_destroy ] ] ], besides: [ :allow_similar ])
    end

    def render_invalid(template)
      respond_to do |format|
        format.html { render template, status: :unprocessable_entity }
        format.json { render_json_error @creator.errors.full_messages, :unprocessable_entity }
      end
    end
end
