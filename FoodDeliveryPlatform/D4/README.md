# Food Delivery Platform - D4

## Description
In this phase of the project, we analysed and compared the performance of the Food Delivery Platform in PostgreSQL and MongoDB. We increased the amount of data from the previous deliverables and used 10 equivalent queries as our baseline. We then selected 5 queries for further optimization, using query rewriting and index creation. Finally, we compared the execution metrics before and after optimization, both for each technique and for the final versions of the queries.

## Technologies

- PostgreSQL 13+
- SQL / PL/pgSQL
- DBeaver
- MongoDB
- MongoDB Compass (MONGOSH shell)
- JavaScript
- Git & GitHub

## Installation

### PostgreSQL

1. Open DBeaver and connect to the PostgreSQL database.
2. Run `schema.sql` to create the tables and their constraints. This script drops the existing tables, so only run it at the beginning in a test database.
3. Run `data_d4.sql` to populate the tables with the larger dataset, including 12,000 orders, 10,000 reviews and 10,000 GPS points.
4. Open `benchmarks.sql` and run the queries section by section:
   - **1. Baseline queries:** Measure the initial performance of the 10 equivalent queries without the additional D4 indexes.
   - **2.1. Rewriting Only:** Test the rewritten queries without additional indexes.
   - **2.2. Index Only:** Test the original queries with the corresponding indexes.
   - **2.3. Full Optimization:** Test the final queries using query rewriting, indexes or both. Remove the indexes created during the previous tests before running this section, since the script creates them again.
5. The `indexes.sql` file contains the indexes designed for PostgreSQL, including an alternative index that was tested and removed. Use this file to install the indexes if they are not already present.
6. The `optimization.sql` file contains the final versions of the 5 optimized queries without the profiling commands. Run these queries after the final indexes have been created.

### MongoDB

1. Open MongoDB Compass, connect to the local server and open the MONGOSH shell.
2. Run the `setup.js` script from D3 to create the collections and their validation rules. This script deletes the existing collections, so only run it at the beginning in a test database.
3. In PostgreSQL, run the migration queries on the populated D4 database and export their results as JSON files.
4. Import each JSON file into its corresponding MongoDB collection:

   | Migration query | MongoDB collection |
   | --- | --- |
   | `(M)restaurants.sql` | `restaurants` |
   | `(M)orders.sql` | `orders` |
   | `(M)driver_account.sql` | `drivers` |
   | `(M)driver_location.sql` | `driver_locations` |

5. Check that the imported data is consistent with PostgreSQL, then open `benchmarks.js` and run the queries section by section:
   - **1. Baseline queries:** Measure the initial performance of the 10 equivalent queries without the additional D4 indexes. Use the modified version of Q3 for the comparison with PostgreSQL.
   - **2.1. Rewriting Only:** Test the rewritten aggregation queries.
   - **2.2. Index Only:** Test the original queries with indexes, including alternative index types.
   - **2.3. Full Optimization:** Test the final versions of the 5 selected queries with their corresponding optimizations.
6. The `indexes.js` file contains the indexes designed for MongoDB. Run it after the benchmark if the final indexes have been removed by the cleanup commands.
7. The `optimization.js` file contains the final versions of the 5 optimized queries without the profiling commands.

### Performance Results

- `benchmarks.csv` contains the recorded execution metrics for the different benchmark stages in PostgreSQL and MongoDB, including execution times, planning times where available, estimated costs or documents examined, scan types and speedup ratios.
- The D4 analysis report presents the performance comparison, charts, technical justification of the optimizations and discussion of the trade-offs between both database systems.

## Project Objectives

- Increase the size of the dataset to evaluate performance on a larger workload.
- Analyse the initial performance of 10 equivalent queries in PostgreSQL and MongoDB.
- Identify the bottlenecks of the 5 selected queries using `EXPLAIN (ANALYZE, BUFFERS)` and `explain("executionStats")`.
- Improve query performance through structural rewriting and index creation.
- Evaluate the individual and combined impact of the optimization techniques.
- Compare different index types and discuss their advantages and trade-offs.
- Compare the performance of PostgreSQL and MongoDB using the same underlying data.
