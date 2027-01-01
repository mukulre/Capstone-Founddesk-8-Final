const test=require("node:test"),assert=require("node:assert/strict");
const {validDate,initialItems,summarize,filterItems,registerItem,toggleReturn}=require("../site/items.js");
const sample={description:"Blue water bottle",location:"Library",category:"Accessories",foundDate:"2026-12-28"};
test("six seed items and independent copies",()=>{let x=initialItems();assert.deepEqual(summarize(x),{total:6,unclaimed:4,returned:2});x[0].status="Returned";assert.equal(initialItems()[0].status,"Unclaimed");});
test("category, location and case-insensitive ID filters",()=>{assert.deepEqual(filterItems(initialItems(),"Stationery"," library ").map(x=>x.id),["F101"]);assert.equal(filterItems(initialItems(),"","f103").length,1);});
test("register creates new unclaimed item without mutating old records",()=>{let x=initialItems(),next=registerItem(x,sample);assert.equal(next.at(-1).id,"F107");assert.deepEqual(summarize(next),{total:7,unclaimed:5,returned:2});assert.equal(x.length,6);});
test("reject blank, unknown category and invalid calendar date",()=>{assert.throws(()=>registerItem(initialItems(),{...sample,description:" "}));assert.throws(()=>registerItem(initialItems(),{...sample,category:"Unknown"}));assert.throws(()=>registerItem(initialItems(),{...sample,foundDate:"2026-02-30"}));});
test("valid dates check real calendar dates",()=>{assert.equal(validDate("2024-02-29"),true);assert.equal(validDate("2026-02-29"),false);assert.equal(validDate("12/28/2026"),false);});
test("mark returned and undo restores summary",()=>{let x=toggleReturn(initialItems(),"F101");assert.deepEqual(summarize(x),{total:6,unclaimed:3,returned:3});assert.deepEqual(summarize(toggleReturn(x,"F101")),{total:6,unclaimed:4,returned:2});});

// FoundDesk v2 automated tests

const {
    calculateAgeDays,
    isReviewDue,
    countReviewDue,
    summarizeWithReview,
    filterItemsWithReview,
    getReviewInfo
} = require("../site/items.js");

test("v2: exactly seven calendar days qualifies for review", () => {
    assert.equal(
        calculateAgeDays("2026-12-20", "2026-12-27"),
        7
    );

    const item = initialItems().find(x => x.id === "F102");

    assert.equal(isReviewDue(item, "2026-12-27"), true);
    assert.equal(isReviewDue(item, "2026-12-26"), false);
});

test("v2: six-day and future-dated items are excluded", () => {
    const items = initialItems();

    const sixDayItem = items.find(x => x.id === "F103");

    assert.equal(
        calculateAgeDays(sixDayItem.foundDate, "2027-01-01"),
        6
    );

    assert.equal(
        isReviewDue(sixDayItem, "2027-01-01"),
        false
    );

    const futureItem = {
        id: "F999",
        foundDate: "2026-12-30",
        status: "Unclaimed"
    };

    assert.equal(
        isReviewDue(futureItem, "2026-12-28"),
        false
    );

    assert.equal(
        getReviewInfo(futureItem, "2026-12-28").indication,
        "Future date"
    );
});

test("v2: returned items are excluded from review count", () => {
    const items = initialItems();

    assert.equal(
        countReviewDue(items, "2026-12-28"),
        2
    );

    const returnedItem = items.find(x => x.id === "F105");

    assert.equal(
        isReviewDue(returnedItem, "2026-12-28"),
        false
    );

    assert.deepEqual(
        summarizeWithReview(items, "2026-12-28"),
        {
            total: 6,
            unclaimed: 4,
            returned: 2,
            reviewDue: 2
        }
    );
});

test("v2: review due filter combines with category and search", () => {
    const items = initialItems();

    const filtered = filterItemsWithReview(
        items,
        "Stationery",
        "Library",
        true,
        "2026-12-28"
    );

    assert.deepEqual(
        filtered.map(item => item.id),
        ["F101"]
    );

    // Global count must remain independent of queue filters.
    assert.equal(
        countReviewDue(items, "2026-12-28"),
        2
    );
});

test("v2: registering, returning and undoing updates review count", () => {
    let items = initialItems();

    assert.equal(countReviewDue(items), 2);

    items = registerItem(items, {
        description: "Blue water bottle",
        location: "Library",
        category: "Accessories",
        foundDate: "2026-12-21"
    });

    assert.equal(items.at(-1).id, "F107");
    assert.equal(countReviewDue(items), 3);

    items = toggleReturn(items, "F107");

    assert.equal(countReviewDue(items), 2);

    items = toggleReturn(items, "F107");

    assert.equal(countReviewDue(items), 3);

    assert.equal(countReviewDue(initialItems()), 2);
});

test("v2: review count changes with as-of date", () => {
    const items = initialItems();

    assert.equal(countReviewDue(items, "2026-12-28"), 2);
    assert.equal(countReviewDue(items, "2026-12-27"), 2);
    assert.equal(countReviewDue(items, "2026-12-26"), 1);
});test("deliberate failure", () => assert.equal(1, 2));
