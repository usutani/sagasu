# Stops a registration that looks like a duplicate until the client says it isn't, with allow_similar.
module DuplicateChecked
  private
    def similar_to(record)
      record.similar.presence unless ActiveModel::Type::Boolean.new.cast(params[:allow_similar])
    end

    def render_similar
      respond_to do |format|
        format.html { render :new, status: :unprocessable_entity }
        format.json { render :similar, status: :conflict }
      end
    end
end
