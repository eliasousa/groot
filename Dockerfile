# Groot in production, for self-hosting: see "Run it" in README.md.
ARG RUBY_VERSION=4.0.10
FROM ruby:$RUBY_VERSION-slim AS base
WORKDIR /rails
ENV RAILS_ENV=production BUNDLE_DEPLOYMENT=1 BUNDLE_PATH=/usr/local/bundle BUNDLE_WITHOUT=development:test

FROM base AS build
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists/*
COPY .ruby-version Gemfile Gemfile.lock ./
RUN bundle install && rm -rf ~/.bundle "$BUNDLE_PATH"/ruby/*/cache
COPY . .
RUN bundle exec bootsnap precompile -j 1 --gemfile app/ lib/ && \
    SECRET_KEY_BASE_DUMMY=1 bin/rails assets:precompile

FROM base
RUN useradd --uid 1000 --create-home --shell /bin/bash rails
COPY --from=build $BUNDLE_PATH $BUNDLE_PATH
COPY --from=build --chown=rails:rails /rails /rails
USER rails
VOLUME /rails/storage
EXPOSE 4100
CMD ["sh", "-c", "bin/rails db:prepare && exec bin/rails server -b 0.0.0.0 -p 4100"]
