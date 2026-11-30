CREATE TABLE IF NOT EXISTS anchoring_events (
    block_num       Int64,
    block_timestamp DateTime64(3, 'UTC'),
    tx_idx          Int32,
    log_idx         Int32,
    tx_hash         String,
    event           LowCardinality(String),
    caller          String,
    registryId      UInt64,
    recordId        UInt64
) ENGINE = ReplacingMergeTree()
PARTITION BY toYYYYMM(block_timestamp)
ORDER BY (registryId, block_num, log_idx)
SETTINGS default_compression_codec = 'ZSTD(1)'
