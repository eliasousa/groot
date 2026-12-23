# frozen_string_literal: true

# Splits a contribution among the classes below their goals, as docs/requirements.md describes ("Onde aportar").
#
# It counts in exact fractions, because a third rounded down would lose a unit that fits. Quantities are rounded
# down and the cost of each purchase up, to the cent.
class Contribution::Suggestion
  CENT = 1/100r
  # A class closer to its goal than this, in reais, is already there.
  TOLERANCE = 5/1000r

  Notice = Data.define(:reason, :asset_class, :holdings)
  # A class below its goal: how much it lacks and who can receive it.
  Target = Data.define(:asset_class, :goal, :gap, :holdings)

  attr_reader :notices

  def initialize(contribution)
    @contribution = contribution
    @portfolio = contribution.portfolio
    @left = contribution.amount.to_r
    @total_after = @portfolio.value.to_r + @left
    @quantities = Hash.new(0r)
    @notices = []
    @targets = targets.sort_by { -it.gap }

    contribution.mode == "auvp" ? buy_the_best_of_each_class : buy_in_proportion
  end

  def purchases
    @quantities.keys.map { |holding| purchase(holding) }.sort_by { -it.cost }
  end

  private

  def targets
    AssetClass.all.filter_map do |asset_class|
      holdings = @portfolio.holdings.select { it.asset_class_key == asset_class.key }
      goal = @portfolio.goal_of(asset_class) * @total_after / 100
      gap = goal - @portfolio.value_of(holdings).to_r
      next if gap <= TOLERANCE

      able = holdings.reject { it.blocked_by(accept_empty: @contribution.accept_empty) }
      next notify(:nobody, asset_class, holdings) if able.empty?

      Target.new(asset_class:, goal:, gap:, holdings: able)
    end
  end

  # From the class that lacks the most, only the holding with the best score, until the class is there.
  def buy_the_best_of_each_class
    @targets.each do |target|
      break if @left < CENT

      best = target.holdings.max_by { [it.score, @portfolio.ideal_percentage_of(it).to_r * @total_after / 100 - it.value.to_r] }
      notify(:unit_too_expensive, target.asset_class) if buy(best, target.gap).zero?
    end
  end

  # Every class gets a part in proportion to what it lacks, and so does every holding inside it.
  def buy_in_proportion
    lacking = @targets.sum(&:gap)
    budget = [@left, lacking].min
    left_out = @left - budget
    gaps = @targets.flat_map do |target|
      gaps = gaps_in(target)
      gaps.map do |holding, gap|
        [holding, gap - buy(holding, [gap, budget * target.gap / lacking * gap / gaps.values.sum].min)]
      end
    end.to_h

    buy_with_what_rounding_left(gaps, left_out)
    @targets.each do |target|
      notify(:unit_too_expensive, target.asset_class) if target.holdings.none? { @quantities.key?(it) }
    end
  end

  # Here only who can receive counts for the ideal of each one.
  def gaps_in(target)
    scores = target.holdings.sum(&:score)
    target.holdings.to_h { [it, target.goal * it.score / scores - it.value.to_r] }.select { |_, gap| gap.positive? }
  end

  # One more unit at a time for who is furthest from the ideal, as long as it doesn't go too far past it. The
  # money left out because no class lacks it isn't there to be spent.
  def buy_with_what_rounding_left(gaps, left_out)
    gaps = gaps.select { |holding, _| holding.asset_class.decimals.zero? }

    loop do
      affordable = gaps.select do |holding, gap|
        gap >= CENT && price(holding) <= gap * 2 && price(holding).ceil(2) <= @left - left_out
      end
      holding, gap = affordable.max_by(&:last)
      break unless holding

      gaps[holding] = gap - buy(holding, price(holding))
    end
  end

  # Buys what fits in the money and gives back what it cost.
  def buy(holding, money)
    quantity = ([money, @left].min / price(holding)).floor(holding.asset_class.decimals)
    return 0r if quantity.zero?

    before = @quantities.key?(holding) ? cost(holding) : 0r
    @quantities[holding] += quantity
    (cost(holding) - before).tap { @left -= it }
  end

  # Fixed income is bought by the real, so its unit is one real.
  def price(holding)
    holding.fixed_income? ? 1r : holding.price_in_reais.to_r
  end

  def cost(holding)
    (@quantities[holding] * price(holding)).ceil(2)
  end

  def purchase(holding)
    Purchase.new(
      holding:, name: holding.name, asset_class_key: holding.asset_class_key, cost: cost(holding).to_d(17),
      quantity: (@quantities[holding].to_d(26) unless holding.fixed_income?)
    )
  end

  def notify(reason, asset_class, holdings = [])
    @notices << Notice.new(reason:, asset_class:, holdings:)
    nil
  end
end
