module Paginated
  PER_PAGE = 50

  private
    def paginate(scope)
      @page = [ params[:page].to_i, 1 ].max
      records = scope.offset((@page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
      @next_page = @page + 1 if records.size > PER_PAGE
      records.first(PER_PAGE)
    end
end
