//indexes.js
// Mongo indexes designed for the 5 queries that we optimized.

use food_delivery;

//For Q3 (Query 5 on MongoDB D3) and Q8 (Query 10 on MongoDB D3)
// Single-key B-tree index on the order status. It is used by $match in both of the queries.
db.orders.createIndex({status: 1});

//Q5 (Query 7 on MongoDB D3)
//Multikey B-tree index. It is used by the distinct on the ordered dishes.
db.orders.createIndex({"items.menu_item_id":1});

//Q6 (Query 8 on MongoDB D3)
//Single-key B-tree index on the restaurant rating of the review. It is used by the $match.
db.orders.createIndex({"review.restaurant_rating": 1});

//Q10 (Query 12 on Mongo D3)
//Compound B-tree index.
db.drivers.createIndex({location_sharing_consent: 1, availability: 1});


db.orders.getIndexes();
db.drivers.getIndexes();

//An alternative that we check but did not use on Q8 was a hashed index on status.
//We kept the B-tree because it seemed to work best.
// db.orders.createIndex({status: "hashed"});

//Cleaning the indexes
//db.orders.dropIndex("status_1");
//db.orders.dropIndex("items.menu_item_id_1");
//db.orders.dropIndex("review.restaurant_rating_1");
//db.drivers.dropIndex("location_sharing_consent_1_availability_1");