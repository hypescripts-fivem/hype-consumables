CREATE TABLE IF NOT EXISTS `hype_consumables_drops` (
    `id` VARCHAR(32) NOT NULL,
    `item` VARCHAR(64) NOT NULL,
    `metadata` LONGTEXT NOT NULL,
    `x` FLOAT NOT NULL,
    `y` FLOAT NOT NULL,
    `z` FLOAT NOT NULL,
    `heading` FLOAT NOT NULL DEFAULT 0,
    `owner` VARCHAR(64) NULL DEFAULT NULL,
    `created_at` INT NOT NULL,
    PRIMARY KEY (`id`)
);


-- Admin panel (/consumablesadmin) overrides. Created automatically on start as well.
CREATE TABLE IF NOT EXISTS `hype_consumables_settings` (
    `key` VARCHAR(32) NOT NULL,
    `value` LONGTEXT NOT NULL,
    PRIMARY KEY (`key`)
);
