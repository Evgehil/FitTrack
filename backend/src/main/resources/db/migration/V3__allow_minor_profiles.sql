ALTER TABLE accounts DROP CONSTRAINT accounts_age_check;
ALTER TABLE accounts ADD CONSTRAINT accounts_age_check CHECK (age BETWEEN 1 AND 100);
