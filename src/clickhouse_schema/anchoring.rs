use super::{BackfillPolicy, ClickHouseObject, ClickHouseObjectKind};

const ANCHORING_EVENTS_SCHEMA: &str = include_str!("../../db/clickhouse/anchoring_events.sql");
const ANCHORING_EVENTS_SELECT: &str =
    include_str!("../../db/clickhouse/anchoring_events_select.sql");

/// NVNM's anchoring events keyed by registry: `registryId` is not a topic, so the
/// signature-decoded CTE would decode every anchoring log to find one registry's.
pub const OBJECTS: &[ClickHouseObject] = &[
    ClickHouseObject {
        name: "anchoring_events",
        kind: ClickHouseObjectKind::Table(ANCHORING_EVENTS_SCHEMA),
        depends_on: &["logs"],
        public_query: true,
        block_column: Some("block_num"),
        backfill: Some(BackfillPolicy::Ranged {
            select_sql: ANCHORING_EVENTS_SELECT,
        }),
    },
    ClickHouseObject {
        name: "anchoring_events_mv",
        kind: ClickHouseObjectKind::MaterializedView {
            target_table: "anchoring_events",
            select_sql: ANCHORING_EVENTS_SELECT,
        },
        depends_on: &["logs", "anchoring_events"],
        public_query: false,
        block_column: None,
        backfill: None,
    },
];

#[cfg(test)]
mod tests {
    use super::*;
    use crate::query::EventSignature;

    /// The select's header lists the events it decodes; each one's selector must name it.
    #[test]
    fn select_names_each_event_by_its_selector() {
        let signatures: Vec<_> = ANCHORING_EVENTS_SELECT
            .lines()
            .filter_map(|line| line.strip_prefix("--   "))
            .collect();
        assert_eq!(
            signatures.len(),
            ANCHORING_EVENTS_SELECT.matches("selector = '0x").count()
        );
        for signature in signatures {
            let event = EventSignature::parse(signature).unwrap();
            let named = format!("selector = '0x{}', '{}'", event.topic0_hex(), event.name);
            assert!(
                ANCHORING_EVENTS_SELECT.contains(&named),
                "missing `{named}`"
            );
        }
    }
}
