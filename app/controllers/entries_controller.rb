# frozen_string_literal: true

class EntriesController < EverydayController
  # More than this is a search to be narrowed down.
  LIMIT = 200

  before_action -> { ask_for_account("entry") }, only: :new
  before_action :set_manual, only: %i[edit update]

  def index
    @accounts = Account.in_order
    load_categories
    @months = months
    @month = month_param unless params[:month] == "all"
    @entries = filtered.includes(:account, :category).newest_first
    @count, @total_cents = @entries.unscope(:includes).pick(Arel.sql("COUNT(*)"), Arel.sql("COALESCE(SUM(amount_cents), 0)"))
    @entries = @entries.limit(LIMIT)
  end

  def new
    @manual = Entry::Manual.new(account_id: params[:account])
    load_categories
  end

  def create
    @manual = Entry::Manual.new(manual_params)
    save(:new, t(".created", description: @manual.description))
  end

  def edit
    load_categories
  end

  def update
    @manual.assign_attributes(manual_params)
    save(:edit, t(".updated", description: @manual.description))
  end

  # Only what the bank itself took back, or what was typed here.
  def destroy
    entry = Entry.gone.or(Entry.manual).find(params[:id])
    entry.destroy!
    redirect_to entries_path(month: entry.counted_on.strftime("%Y-%m")), notice: t(".destroyed", description: entry.description), status: :see_other
  end

  private

  def set_manual
    @manual = Entry::Manual.of(Entry.manual.find(params[:id]))
  end

  def manual_params
    params.expect(entry: %i[description amount direction occurred_on account_id category_id repeats installment installments])
  end

  def save(form, notice)
    if @manual.save
      redirect_to entries_path(month: @manual.occurred_on.strftime("%Y-%m")), notice:, status: :see_other
    else
      load_categories
      render form, status: :unprocessable_content
    end
  end

  # Every month there are entries in, the newest first. What is still to come isn't offered.
  def months
    first = [Entry.minimum(:counted_on), Date.current].compact.min
    (first..Date.current).map(&:beginning_of_month).uniq.reverse
  end

  def filtered
    entries = Entry.where(counted_on: ..Date.current.end_of_month)
    entries = entries.in_month(@month) if @month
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
