class AccessTokensController < ApplicationController
  def create
    access_token = Current.user.access_tokens.create(params.expect(access_token: [ :name, :permission ]))

    if access_token.persisted?
      flash[:access_token] = access_token.token
      redirect_to profile_path
    else
      redirect_to profile_path, alert: access_token.errors.full_messages.to_sentence
    end
  end

  def destroy
    Current.user.access_tokens.find(params[:id]).destroy!
    redirect_to profile_path, notice: "アクセストークンを削除しました", status: :see_other
  end
end
