class PartialDateValidator < ActiveModel::EachValidator
  def validate_each(record, attribute, value)
    record.errors.add attribute, :invalid_partial_date unless PartialDate.valid?(value)
  end
end
