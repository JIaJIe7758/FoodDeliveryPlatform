--In our MongoDB model the driver's locations are stored in two places:
-- 1. driver_location collection: the full GPS history, with one document per point. This is created in the migration scrip "_M_driver_location.sql",
-- and used, for example, to count the GPS points of each driver in query 11.
-- 2. last_location filed, which is inside each driver document. This is the most recent position of the driver
-- This is used to know where the drivers are in the moment without having to read the whole history, and it is used in queries 12 and 13.

-- Since PostgreSQL does not have a column with the last position, we need to calculate it in this script. The GPS point with the latest location_time (MAX) of each driver.
-- Drivers without GPS points (no location sharing consent) get null in last_location.
SELECT COALESCE(jsonb_agg(doc ORDER BY driver_account_id), '[]'::jsonb)::text AS mongo_json
FROM (
    SELECT d.driver_account_id,
           jsonb_build_object(
              '_id', jsonb_build_object('$numberInt', d.driver_account_id::text),
              'full_name', d.full_name,
              'telephone', d.telephone,
              'vehicle_type', d.vehicle_type,
              'availability', d.availability,
              'location_sharing_consent', d.location_sharing_consent,
              'last_location', CASE WHEN dl.location_id IS NULL THEN 'null'::jsonb ELSE
                  jsonb_build_object(
                      'point', jsonb_build_object(
                          'type', 'Point',
                          'coordinates', jsonb_build_array(
                              jsonb_build_object('$numberDouble', dl.longitude::text),
                              jsonb_build_object('$numberDouble', dl.latitude::text)
                          )
                      ),
                      'recorded_at', jsonb_build_object('$date', to_char(dl.location_time, 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'))
                  ) END
           ) AS doc
    FROM driver_account d
    LEFT JOIN driver_location dl
      ON dl.driver_account_id = d.driver_account_id
     AND dl.location_time = (SELECT MAX(dl2.location_time)
                             FROM driver_location dl2
                             WHERE dl2.driver_account_id = d.driver_account_id)
) AS x;

