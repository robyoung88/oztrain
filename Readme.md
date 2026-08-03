# Oztrain

Testing out the Readme

```mermaid
classDiagram
    A <|-- B
```

```mermaid
---
  config:
    class:
      hideEmptyMembersBox: true
---
classDiagram
    class NewsegsModuleResult {
        +str run_module_uuid
        +float last_run
        +np.ndarray meters*
        +np.ndarray dsm*
        +get_meter_names() Sequence[str]*
        +get_meter_types() Sequence[str]*
        +get_dsm_names() Sequence[str]*
        +get_dsm_types() Sequence[str]*
        +meters_to_pandas() pd.DataFrame
        +dsm_to_pandas() pd.DataFrame
    }
```

```mermaid
    info
```
