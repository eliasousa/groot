# frozen_string_literal: true

class EntriesController < EverydayController
  # More than this is a search to be narrowed down.
  LIMIT = 200

  def index
    @accounts = Account.in_order.load
    ActiveRecord::Associations::Preloader.new(records: @accounts.select(&:card?), associations: :bills).call
    load_categories
    @months = months
    @entries = filtered.includes(:account, :category).newest_first
    @count, @total_cents = @entries.unscope(:includes).pick(Arel.sql("COUNT(*)"), Arel.sql("COALESCE(SUM(amount_cents), 0)"))
    @entries = @entries.limit(LIMIT)
  end

  # Only what the bank itself took back.
  def destroy
    entry = Entry.gone.find(params[:id])
    entry.destroy!
    redirect_back_or_to entries_path, notice: t(".destroyed", description: entry.description), status: :see_other
  end

  private

  # Every month there are entries in, the newest first. What is still to come isn't offered.
  def months
    first = Entry.minimum(:counted_on) || Date.current
    (first..Date.current).map(&:beginning_of_month).uniq.reverse
  end

  def filtered
    entries = Entry.where(counted_on: ..Date.current.end_of_month)
    entries = entries.in_month(month_param) unless params[:month] == "all"
    entries = entries.where(account_id: params[:account]) if params[:account].present?
    entries = entries.search(params[:q]) if params[:q].present?
    in_category(entries)
  end

  def in_category(entries)
    case params[:category]
    when nil, "" then entries
    when "none" then entries.unconfirmed
    else entries.where(category_id: Category.find(params[:category]).family_ids)
    end
  end
end
