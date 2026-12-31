"use strict";

const {
    validDate,
    initialItems,
    registerItem,
    toggleReturn,
    summarizeWithReview,
    filterItemsWithReview,
    getReviewInfo,
    DEFAULT_REVIEW_DATE
} = FoundDesk;

const el = id => document.getElementById(id);
const key = "founddesk-items-v1";

let items = initialItems();

// Restore saved browser-local records.
try {
    const raw = localStorage.getItem(key);

    if (raw) {
        const data = JSON.parse(raw);

        if (
            Array.isArray(data) &&
            data.every(item =>
                item &&
                [
                    "id",
                    "description",
                    "location",
                    "category",
                    "foundDate",
                    "status"
                ].every(field => typeof item[field] === "string") &&
                ["Stationery", "Electronics", "Accessories"]
                    .includes(item.category) &&
                ["Unclaimed", "Returned"].includes(item.status) &&
                validDate(item.foundDate)
            )
        ) {
            items = data;
        }
    }
} catch {
    // Fall back to sample records.
}

function save() {
    try {
        localStorage.setItem(key, JSON.stringify(items));
    } catch {
        el("message").textContent =
            "Storage unavailable; changes last until reload.";
    }
}

function make(tag, className = "", value) {
    const element = document.createElement(tag);

    if (className) {
        element.className = className;
    }

    if (value !== undefined) {
        element.textContent = value;
    }

    return element;
}

function getReviewDate() {
    const value = el("review-date").value;

    return validDate(value) ? value : null;
}

function render() {
    const reviewDate = getReviewDate();

    // Do not calculate review eligibility from an invalid date.
    if (!reviewDate) {
        el("review-due").textContent = "—";
        el("result-count").textContent =
            "Enter a valid review as-of date.";
        el("items").replaceChildren();
        return;
    }

    // Global dashboard counts are independent of filters.
    const totals = summarizeWithReview(items, reviewDate);

    for (const field of ["total", "unclaimed", "returned"]) {
        el(field).textContent = totals[field];
    }

    el("review-due").textContent = totals.reviewDue;

    // Combine category, search and review-due-only filters.
    const visible = filterItemsWithReview(
        items,
        el("category").value,
        el("search").value,
        el("review-due-only").checked,
        reviewDate
    );

    el("result-count").textContent =
        `Showing ${visible.length} of ${items.length} items`;

    el("items").replaceChildren();

    if (!visible.length) {
        el("items").append(
            make("p", "muted", "No matching items.")
        );
    }

    for (const item of visible) {
        const card = make("article", "item");
        const details = make("div");
        const tags = make("div", "tags");

        // Preserve original category and status tags.
        tags.append(
            make("span", "tag", item.category),
            make(
                "span",
                "tag " + item.status.toLowerCase(),
                item.status
            )
        );

        const review = getReviewInfo(item, reviewDate);

        // Display review eligibility without changing item status.
        if (review.reviewDue) {
            tags.append(
                make("span", "tag review-due-tag", "Review due")
            );
        } else if (review.indication === "Future date") {
            tags.append(
                make("span", "tag future-date-tag", "Future date")
            );
        }

        const description = make("h3", "", item.description);

        const location = make(
            "p",
            "",
            `${item.id} · ${item.location} · Found ${item.foundDate}`
        );

        let ageText;

        if (review.ageDays === null) {
            ageText = "Age unavailable";
        } else if (review.ageDays < 0) {
            ageText =
                `Found date is ${Math.abs(review.ageDays)} ` +
                "calendar day(s) after review date";
        } else {
            ageText = `Age: ${review.ageDays} calendar day(s)`;
        }

        const age = make("p", "item-age", ageText);

        details.append(tags, description, location, age);

        const action = make(
            "button",
            item.status === "Returned" ? "secondary" : "",
            item.status === "Unclaimed"
                ? "Mark returned"
                : "Undo return"
        );

        action.type = "button";

        action.setAttribute(
            "aria-label",
            `${action.textContent} ${item.id}`
        );

        action.addEventListener("click", () => {
            items = toggleReturn(items, item.id);

            el("message").textContent =
                `${item.id} updated.`;

            save();
            render();
        });

        card.append(details, action);
        el("items").append(card);
    }
}

// Register a new item.
el("register").addEventListener("submit", event => {
    event.preventDefault();

    try {
        items = registerItem(items, {
            description: el("description").value,
            location: el("location").value,
            category: el("new-category").value,
            foundDate: el("found-date").value
        });

        el("message").textContent =
            `Item ${items.at(-1).id} registered.`;

        el("register").reset();

        save();
        render();
    } catch (error) {
        el("message").textContent = error.message;
    }
});

// Existing filters.
el("category").addEventListener("change", render);
el("search").addEventListener("input", render);

// New v2 controls.
el("review-date").addEventListener("input", render);
el("review-date").addEventListener("change", render);
el("review-due-only").addEventListener("change", render);

// Restore the sample dataset and default controls.
el("reset").addEventListener("click", () => {
    items = initialItems();

    el("category").value = "";
    el("search").value = "";
    el("review-date").value = DEFAULT_REVIEW_DATE;
    el("review-due-only").checked = false;

    el("register").reset();

    el("message").textContent = "Demo reset.";

    save();
    render();
});

// Display release version.
fetch("version.json", { cache: "no-store" })
    .then(response => {
        if (!response.ok) {
            throw Error("Version unavailable");
        }

        return response.json();
    })
    .then(version => {
        el("release").textContent =
            "Release " + version.version;
    })
    .catch(() => {
        el("release").textContent =
            "Release unavailable";
    });

// Initialize v2 review controls.
el("review-date").value = DEFAULT_REVIEW_DATE;
el("review-due-only").checked = false;

render();