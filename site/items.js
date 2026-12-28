(function (root) {
    "use strict";

    // FoundDesk v2 configuration
    const categories = ["Stationery", "Electronics", "Accessories"];
    const DEFAULT_REVIEW_DATE = "2026-12-28";
    const REVIEW_THRESHOLD_DAYS = 7;
    const MS_PER_DAY = 24 * 60 * 60 * 1000;

    // Original FoundDesk dataset
    const seed = [
        {
            id: "F101",
            description: "Blue notebook",
            location: "Library",
            category: "Stationery",
            foundDate: "2026-12-18",
            status: "Unclaimed"
        },
        {
            id: "F102",
            description: "Black wireless mouse",
            location: "Computer lab",
            category: "Electronics",
            foundDate: "2026-12-20",
            status: "Unclaimed"
        },
        {
            id: "F103",
            description: "Green pencil case",
            location: "Classroom",
            category: "Stationery",
            foundDate: "2026-12-26",
            status: "Unclaimed"
        },
        {
            id: "F104",
            description: "Umbrella",
            location: "Library",
            category: "Accessories",
            foundDate: "2026-12-27",
            status: "Unclaimed"
        },
        {
            id: "F105",
            description: "USB cable",
            location: "Computer lab",
            category: "Electronics",
            foundDate: "2026-12-17",
            status: "Returned"
        },
        {
            id: "F106",
            description: "Grey scarf",
            location: "Cafeteria",
            category: "Accessories",
            foundDate: "2026-12-22",
            status: "Returned"
        }
    ];

    // Validate dates in YYYY-MM-DD format
    function validDate(value) {
        if (
            typeof value !== "string" ||
            !/^\d{4}-\d{2}-\d{2}$/.test(value)
        ) {
            return false;
        }

        const date = new Date(value + "T00:00:00Z");

        return (
            !Number.isNaN(date.valueOf()) &&
            date.toISOString().slice(0, 10) === value
        );
    }

    // Return a fresh copy of the original dataset
    function initialItems() {
        return seed.map(item => ({ ...item }));
    }

    // Original dashboard summary
    function summarize(items) {
        const unclaimed = items.filter(
            item => item.status === "Unclaimed"
        ).length;

        return {
            total: items.length,
            unclaimed,
            returned: items.length - unclaimed
        };
    }

    // Original category and text search
    function filterItems(items, category, query) {
        const q = query.trim().toLowerCase();

        return items.filter(item =>
            (!category || item.category === category) &&
            [
                item.description,
                item.location,
                item.id
            ].some(value =>
                value.toLowerCase().includes(q)
            )
        );
    }

    // Register a new found item
    function registerItem(items, input) {
        const description = input.description.trim();
        const location = input.location.trim();

        if (
            !description ||
            description.length > 80 ||
            !location ||
            location.length > 60 ||
            !categories.includes(input.category) ||
            !validDate(input.foundDate)
        ) {
            throw Error("Enter valid item details and found date.");
        }

        const max = items.reduce(
            (number, item) =>
                Math.max(number, Number(item.id.slice(1)) || 0),
            100
        );

        return [
            ...items,
            {
                id: "F" + (max + 1),
                description,
                location,
                category: input.category,
                foundDate: input.foundDate,
                status: "Unclaimed"
            }
        ];
    }

    // Mark item returned or undo return
    function toggleReturn(items, id) {
        return items.map(item =>
            item.id === id
                ? {
                    ...item,
                    status:
                        item.status === "Unclaimed"
                            ? "Returned"
                            : "Unclaimed"
                }
                : item
        );
    }

    // =====================================================
    // NEW FEATURE 1: Calculate age in whole calendar days
    // =====================================================

    function calculateAgeDays(foundDate, reviewDate = DEFAULT_REVIEW_DATE) {
        if (!validDate(foundDate) || !validDate(reviewDate)) {
            return null;
        }

        const found = Date.parse(foundDate + "T00:00:00Z");
        const review = Date.parse(reviewDate + "T00:00:00Z");

        return Math.round((review - found) / MS_PER_DAY);
    }

    // =====================================================
    // NEW FEATURE 2: Determine review eligibility
    // =====================================================

    function isReviewDue(item, reviewDate = DEFAULT_REVIEW_DATE) {
        if (!item || item.status !== "Unclaimed") {
            return false;
        }

        const age = calculateAgeDays(item.foundDate, reviewDate);

        return age !== null && age >= REVIEW_THRESHOLD_DAYS;
    }

    // =====================================================
    // NEW FEATURE 3: Calculate global review-due count
    // =====================================================

    function countReviewDue(items, reviewDate = DEFAULT_REVIEW_DATE) {
        return items.filter(item =>
            isReviewDue(item, reviewDate)
        ).length;
    }

    // =====================================================
    // NEW FEATURE 4: Dashboard summary with review count
    // =====================================================

    function summarizeWithReview(items, reviewDate = DEFAULT_REVIEW_DATE) {
        return {
            ...summarize(items),
            reviewDue: countReviewDue(items, reviewDate)
        };
    }

    // =====================================================
    // NEW FEATURE 5: Combined review-due filtering
    // =====================================================

    function filterItemsWithReview(
        items,
        category = "",
        query = "",
        reviewDueOnly = false,
        reviewDate = DEFAULT_REVIEW_DATE
    ) {
        const filtered = filterItems(items, category, query);

        if (!reviewDueOnly) {
            return filtered;
        }

        return filtered.filter(item =>
            isReviewDue(item, reviewDate)
        );
    }

    // =====================================================
    // NEW FEATURE 6: Age and review-status indication
    // =====================================================

    function getReviewInfo(item, reviewDate = DEFAULT_REVIEW_DATE) {
        const ageDays = calculateAgeDays(
            item.foundDate,
            reviewDate
        );

        if (ageDays === null) {
            return {
                ageDays: null,
                reviewDue: false,
                indication: "Invalid date"
            };
        }

        if (ageDays < 0) {
            return {
                ageDays,
                reviewDue: false,
                indication: "Future date"
            };
        }

        if (item.status === "Returned") {
            return {
                ageDays,
                reviewDue: false,
                indication: "Returned"
            };
        }

        if (ageDays >= REVIEW_THRESHOLD_DAYS) {
            return {
                ageDays,
                reviewDue: true,
                indication: "Review due"
            };
        }

        return {
            ageDays,
            reviewDue: false,
            indication: "Not due"
        };
    }

    // Export original and new functions
    const api = {
        validDate,
        initialItems,
        summarize,
        filterItems,
        registerItem,
        toggleReturn,

        DEFAULT_REVIEW_DATE,
        REVIEW_THRESHOLD_DAYS,
        calculateAgeDays,
        isReviewDue,
        countReviewDue,
        summarizeWithReview,
        filterItemsWithReview,
        getReviewInfo
    };

    if (typeof module !== "undefined" && module.exports) {
        module.exports = api;
    } else {
        root.FoundDesk = api;
    }

})(typeof globalThis !== "undefined" ? globalThis : this);