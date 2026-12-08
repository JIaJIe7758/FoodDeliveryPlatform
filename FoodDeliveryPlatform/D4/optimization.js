//optimization.js

use food_delivery;

//Q3 (Query 5 on MongoDB D3)- the 10 best-selling menu items and their food type.
//Not rewritten, but uses indexes on status.
db.orders.aggregate([
  {$match: {status: "delivered"}},
  {$unwind: "$items"},
  {$group:{
    _id:{menu_item_id: "$items.menu_item_id", dish: "$items.name", food_type:"$restaurant.food_type" },
    units_sold: {$sum: "$items.quantity"}
  }},
  {$sort:{units_sold: -1}},
  {$limit: 10}
]);

//Q5 (Query 7 on MongoDB D3)- Available dishes that were never ordered.
//Rewritten. The orders are now read only once with distinct instead of one $lookup per dish.
//It uses an index on items.menu_item_id
const ordered_dishes = db.orders.distinct("items.menu_item_id");
db.orders.explain("executionStats").distinct("items.menu_item_id");
db.restaurants.aggregate([
  {$unwind: "$menu"},
  {$match: { "menu.is_available": true, "menu.menu_item_id": { $nin: ordered_dishes } }},
  {$project: { _id: 0, restaurant: "$name", dish: "$menu.name", price: "$menu.price" }}
]);

//Q6 (Query 8 on MongoDB D3)- Restaurants with the most negative reviews (1 or 2 stars).
//Rewritten. The comments were removed
//Uses an index on review.restaurant_rating.
db.orders.aggregate([
  {$match:{"review.restaurant_rating": {$lte: 2}}},
  {$group:{
    _id:"$restaurant.name",
    negative_reviews: {$sum: 1}
  }},
  {$sort:{negative_reviews: -1}}
]);

// Q8 (Query 10 on Mongo D3)- Revenue lost to cancellations and at what stage.
//Not rewritten. Uses an index on status.
db.orders.aggregate([
  { $match: { status: "cancelled" } },
  { $group: {
      _id: { $cond: [ "$driver", "After driver assigned", "Before driver assigned" ] },
      cancelled_orders: { $sum: 1 },
      lost_revenue:     { $sum: "$total_amount" }
  }}
]);

// Q10 (Query 12 on MongoDB D3)- Last position of the drivers that are online and share their location.
//Not rewritten. Uses a compound index on location_sharing_consent and availability.
db.drivers.aggregate([
  { $match: { availability: { $ne: "offline" }, location_sharing_consent: true } },
  { $project: { _id: 0, full_name: 1, availability: 1,
                coordinates: "$last_location.point.coordinates",
                recorded_at: "$last_location.recorded_at" } },
  { $sort: { recorded_at: -1 } }
]);