# frozen_string_literal: true

require "database_cleaner/sequel"

module TestSupport
  module DB
    # Keeps tests isolated from each other's data.
    #
    # - By default each test runs in a transaction rolled back afterwards.
    # - Browser tests (`js!`) can't: the app serves them from another thread
    #   with its own connection, which wouldn't see uncommitted rows. Those
    #   tests commit, and every table is wiped after each test.
    # - Every table is also wiped once before the first test.
    #
    # Adapted from the hanami-minitest generator template.
    module Cleaning
      def self.included(base)
        base.extend(ClassMethods)
      end

      module ClassMethods
        # Commit test data and wipe tables afterwards, instead of rolling back.
        def db_cleaning_with_truncation!
          @db_cleaning_with_truncation = true
        end

        def js! = db_cleaning_with_truncation!

        # Class-level instance variables are not inherited, so look up the
        # ancestry: FeatureTest sets it once for every browser test.
        def db_cleaning_with_truncation?
          ancestors.any? { _1.instance_variable_get(:@db_cleaning_with_truncation) }
        end
      end

      def setup
        Cleaning.once { Cleaning.all_databases.each { Cleaning.wipe(_1) } }

        unless self.class.db_cleaning_with_truncation?
          Cleaning.all_databases.each do |db|
            DatabaseCleaner[:sequel, db: db].strategy = :transaction
            DatabaseCleaner[:sequel, db: db].start
          end
        end

        super
      end

      def teardown
        Cleaning.all_databases.each do |db|
          if self.class.db_cleaning_with_truncation?
            Cleaning.wipe(db)
          else
            DatabaseCleaner[:sequel, db: db].clean
          end
        end

        super
      end

      class << self
        def once
          @cleaned_once ||= false
          return if @cleaned_once

          yield

          @cleaned_once = true
        end

        # Deletes every row of every table except migrations. Foreign key
        # checks are switched off on the same connection meanwhile, since
        # SQLite can't order deletes across tables that reference each other.
        #
        # FTS5 shadow tables (`<virtual>_data`, `_idx`, ...) are skipped:
        # deleting from the virtual table clears them consistently.
        def wipe(db)
          virtual = db[:sqlite_master].where(Sequel.like(:sql, "CREATE VIRTUAL TABLE%")).select_map(:name)
          tables = (db.tables - [:schema_migrations]).reject { |table|
            virtual.any? { table.to_s.start_with?("#{_1}_") }
          }

          db.synchronize do
            db.run("PRAGMA foreign_keys = OFF")
            tables.each { db[_1].delete }
          ensure
            db.run("PRAGMA foreign_keys = ON")
          end
        end

        def all_databases
          @all_databases ||= Hanami.app.with_slices.each_with_object([]) { |slice, dbs|
            next unless slice.key?("db.rom")

            dbs.concat slice["db.rom"].gateways.values.map(&:connection)
          }.uniq
        end
      end
    end
  end
end
