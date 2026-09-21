# Regional Analysis Enhancements Needed

## Current State
The municipality selection section (Section 3.3) currently selects three municipalities based on consumption level (above average, below average, near average) but lacks:
1. Detailed characteristics of each municipality's data
2. Exploration of geographic differences (e.g., San Sebastian on coast)
3. Climate impact analysis
4. Verification that STL decomposition findings hold per region

## Recommended Additions to Section 3.3 (Municipality Selection)

### Subsection to Add: "Geographic and Climatic Context"
After the "Selected Municipalities" subsection, add new content:

**Geographic Characteristics:**
- **Vitoria-Gasteiz**: 
  - Location: Interior Basque Country (900m elevation)
  - Climate: Continental - colder winters, warmer summers
  - Expected pattern: Higher heating demand in winter, cooling in summer
  
- **Donostia/San Sebastian**:
  - Location: Basque Coast (sea level)
  - Climate: Oceanic - mild temperatures year-round
  - Expected pattern: More uniform consumption across seasons, less heating/cooling variation
  
- **Pamplona/Iruña**:
  - Location: Navarra interior
  - Climate: Temperate continental
  - Expected pattern: Moderate seasonal variation

**Data Characteristics by Municipality:**
Create a new table showing for each municipality:
- Mean daily consumption per user (kWh)
- Coefficient of variation (seasonal volatility)
- Daily seasonal strength (F_s) median
- Mean temperature dependence indicator
- Number of active users on typical day
- User composition (residential vs. commercial %)

**Tables to Create:**
```
Table 3.x: Municipal Characteristics Summary
Municipality | Mean kWh/user/day | CV | F_s median | Active Users
Vitoria      | [value]          | [value] | [value] | [value]
Donostia     | [value]          | [value] | [value] | [value]
Pamplona     | [value]          | [value] | [value] | [value]
```

### Results Section Enhancement (Chapter 4)

Add a new subsection: "Geographic Patterns in Forecasting Accuracy"

**Analysis to include:**
1. Do the three models show different performance patterns across municipalities?
2. Does consumption volatility (geographic factor) correlate with forecast error?
3. Do regional seasonality patterns (from STL analysis) match expected climate effects?

**Visualization to create:**
- Regional performance comparison chart (ordered models per municipality)
- Data leakage models marked in contrasting color
- SARIMA errors in Vitoria truncated at 40% MAPE for readability

### Anomaly Detection Section Enhancement (Chapter 4)

Add analysis: "Regional Event Detection Coherence"

For each anomaly event identified:
- Did it occur simultaneously across all three municipalities or only some?
- If regional-specific, can it be tied to local geography/climate?
- Example: December 2021 Omicron wave - did all three see positive residuals?

## Implementation Steps

1. **Data Preparation**: Extract per-municipality statistics from existing analysis
   - Use STL results already computed (Section 3.2)
   - Calculate mean consumption per municipality
   - Tabulate seasonal strength by municipality

2. **Add Geographic Context Table**: 
   - Insert new table after current municipality description
   - Show climate type, elevation, coastal vs. interior
   - Include sample consumption profiles

3. **Add Climate-Aware Analysis**:
   - In Results, add subsection analyzing if climate/geography explain forecast error patterns
   - Cross-reference temperature patterns where available

4. **Enhance Anomaly Visualization**:
   - Create model performance comparison ordered by municipality
   - Show which anomalies are region-wide vs. region-specific
   - Mark synchronized anomalies (all three cities) differently from isolated ones

## Data Sources Already Available

✓ STL decomposition results (Section 3.2)
✓ User counts per municipality per day (metadata)
✓ Sector composition (CNAE breakdown available)
✓ Anomaly dates and residuals (Chapter 4 tables)
✓ Forecast residuals by municipality (already computed)

## Open Questions to Address

1. **Climate effect on consumption**: Does Donostia's oceanic climate produce different seasonal patterns than Vitoria's continental climate?
2. **Coastal effect**: Does San Sebastian's sea breeze affect heating/cooling demand?
3. **Elevation effect**: Does Vitoria's higher elevation influence energy use compared to sea-level Donostia?
4. **Regional synchronization**: When anomalies occur, do all three cities always flag together or can region-specific anomalies be distinguished?
5. **Tourism/seasonality**: Do the coastal city's visitor patterns (Donostia) create different consumption patterns than interior cities?
