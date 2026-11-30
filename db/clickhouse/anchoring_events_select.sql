-- Decodes the registry events of NVNM's anchoring contract:
--   AddRecord(address indexed caller, uint64 registryId, uint64 recordId, uint64 index, string checksum)
--   AddRegistry(address indexed caller, uint64 registryId, string name)
--   GrantRole(address indexed caller, uint64 registryId, string checksum, address account, string role)
--   RevokeRole(address indexed caller, uint64 registryId, string checksum, address account, string role)
--   UpdateRecordStatus(address indexed caller, uint64 registryId, uint64 recordId, uint64 index, string status)
--
-- registryId is data word0 and recordId word1; a uint64 is the low 8 bytes of
-- its word (hex 51..66 and 115..130).
SELECT
    block_num,
    block_timestamp,
    tx_idx,
    log_idx,
    tx_hash,
    multiIf(
        selector = '0x1a3295fa8cc0e28c95d21912c9e6958f3bc740231781f7640ad885c972a352fd', 'AddRecord',
        selector = '0x181791bc379acedd3615cf065d3c275dfa6a3c4614c9065d54c98773f576108d', 'AddRegistry',
        selector = '0x0f49e365baf90deb7d1f63e576637907e12d1ddc75d1ac68894a2bcd192b6ddb', 'GrantRole',
        selector = '0x8236b76cce80eaf69b54d89268d00fda3dec9e5e054f1548ebbb1f8b20b3b08b', 'RevokeRole',
        selector = '0xd7b75457d41293eab4829975c951ce8c53106866f0c429d175fc6c91cdad5ade', 'UpdateRecordStatus',
        ''
    ) AS event,
    concat('0x', lower(substring(topic1, 27))) AS caller,
    reinterpretAsUInt64(reverse(unhex(substring(data, 51, 16)))) AS registryId,
    if(
        event IN ('AddRecord', 'UpdateRecordStatus'),
        reinterpretAsUInt64(reverse(unhex(substring(data, 115, 16)))),
        0
    ) AS recordId
FROM logs
WHERE
    address = '0x0000000000000000000000000000000000000a00'
    AND event != ''
    AND length(topic1) >= 66
    AND length(data) >= 130
