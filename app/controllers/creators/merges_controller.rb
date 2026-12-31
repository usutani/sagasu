class Creators::MergesController < MergesController
  private
    def model = Creator

    # A person and a group are never the same.
    def candidates
      super.where(kind: @record.kind)
    end
end
