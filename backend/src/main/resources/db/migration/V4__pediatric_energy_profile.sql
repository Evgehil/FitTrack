ALTER TABLE accounts DROP CONSTRAINT accounts_height_cm_check;
ALTER TABLE accounts DROP CONSTRAINT accounts_weight_kg_check;

ALTER TABLE accounts
    ADD CONSTRAINT accounts_height_cm_check CHECK (height_cm BETWEEN 45 AND 250),
    ADD CONSTRAINT accounts_weight_kg_check CHECK (weight_kg BETWEEN 3 AND 350),
    ADD COLUMN energy_activity VARCHAR(12)
        CHECK (energy_activity IN ('INACTIVE', 'LOW_ACTIVE', 'ACTIVE', 'VERY_ACTIVE'));
