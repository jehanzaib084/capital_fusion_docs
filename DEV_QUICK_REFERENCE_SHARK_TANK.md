# 🦈 Quick Reference: Shark Tank Deal Types

## For Developers & Product Team

---

## 📋 Deal Structure Enum

```sql
CREATE TYPE deal_structure AS ENUM (
    'straight_equity',        -- Standard: Money for ownership %
    'royalty_only',          -- Kevin's special: No equity, just payments
    'equity_plus_royalty',   -- Hybrid: Equity + ongoing payments
    'line_of_credit',        -- Loan + equity combo
    'licensing',             -- Lori's special: License for royalties
    'contingent',            -- Conditional: Prove first, invest later
    'convertible_note',      -- Debt → Equity conversion
    'revenue_share',         -- % of revenue, no equity
    'syndicate'              -- Multiple investors together
);
```

---

## 🎯 Quick Decision Tree

```
┌─ Need money now? ─────────────────────────┐
│                                            │
├─ YES ─ Want to keep equity? ──────────────┤
│       │                                    │
│       ├─ YES → ROYALTY_ONLY               │
│       │      or LICENSING                 │
│       │                                    │
│       └─ NO → STRAIGHT_EQUITY             │
│            or LINE_OF_CREDIT              │
│                                            │
├─ MAYBE ─ Can you prove concept first? ────┤
│         │                                  │
│         └─ YES → CONTINGENT               │
│                                            │
└─ Need multiple investors? ────────────────┤
          │                                  │
          └─ YES → SYNDICATE                │
```

---

## 💡 When to Use Each Deal Type

### 1. STRAIGHT_EQUITY
**Best for:** SaaS, tech startups, high-growth businesses  
**Investor gets:** Ownership %  
**Entrepreneur gives:** Equity  
**Payment:** None (just equity dilution)  

**Example:**
```json
{
  "deal_structure": "straight_equity",
  "investment_amount": 500000,
  "equity_requested": 20,
  "valuation_proposed": 2500000
}
```

---

### 2. ROYALTY_ONLY
**Best for:** Product businesses, retail, e-commerce  
**Investor gets:** $ per unit or % of revenue  
**Entrepreneur gives:** No equity!  
**Payment:** Monthly/quarterly royalties  

**Example:**
```json
{
  "deal_structure": "royalty_only",
  "investment_amount": 200000,
  "royalty_per_unit": 3.50,
  "royalty_cap": 300000,
  "perpetual_royalty_amount": 1.00
}
```

**Translation:** 
- Investor gives Rs. 200,000
- Gets Rs. 3.50 per unit sold
- Stops at Rs. 300,000 total
- Then Rs. 1.00 per unit forever

---

### 3. EQUITY_PLUS_ROYALTY
**Best for:** Established businesses needing growth capital  
**Investor gets:** Equity % + royalty payments  
**Entrepreneur gives:** Some equity + pay per sale  
**Payment:** Royalties until cap reached  

**Example:**
```json
{
  "deal_structure": "equity_plus_royalty",
  "investment_amount": 300000,
  "equity_requested": 15,
  "royalty_percentage": 5,
  "royalty_until_recoup": true
}
```

**Translation:**
- Investor gets 15% ownership
- PLUS 5% of revenue until Rs. 300,000 recouped
- Then royalty stops, equity remains

---

### 4. LINE_OF_CREDIT
**Best for:** Working capital, inventory, expansion  
**Investor gets:** Loan repayment + equity  
**Entrepreneur gives:** Monthly payments + ownership  
**Payment:** Monthly loan payments  

**Example:**
```json
{
  "deal_structure": "line_of_credit",
  "investment_amount": 400000,
  "loan_amount": 400000,
  "interest_rate": 10,
  "loan_term_months": 36,
  "equity_requested": 20
}
```

**Translation:**
- Rs. 400,000 loan at 10% for 3 years
- Monthly payment: ~Rs. 12,900
- PLUS investor owns 20% forever

---

### 5. LICENSING
**Best for:** Inventors, product creators without infrastructure  
**Investor gets:** Right to manufacture/sell product  
**Entrepreneur gives:** Licensing rights  
**Payment:** Royalty % from investor's sales  

**Example:**
```json
{
  "deal_structure": "licensing",
  "licensing_fee": 50000,
  "licensing_royalty_percentage": 7,
  "licensing_territory": "Pakistan",
  "licensing_duration_years": 5,
  "exclusive_license": true
}
```

**Translation:**
- Rs. 50,000 upfront
- Investor sells product
- Entrepreneur gets 7% of sales
- 5-year exclusive deal

---

### 6. CONTINGENT
**Best for:** Unproven businesses, early stage  
**Investor gets:** Investment ONLY if milestones met  
**Entrepreneur gives:** Must prove concept first  
**Payment:** None until milestones achieved  

**Example:**
```json
{
  "deal_structure": "contingent",
  "investment_amount": 500000,
  "equity_requested": 20,
  "is_contingent": true,
  "contingency_conditions": {
    "sales_target": 1000000,
    "timeframe_months": 12,
    "customer_target": 500
  },
  "contingency_deadline": "2026-09-30"
}
```

**Translation:**
- Hit Rs. 1M sales + 500 customers in 12 months
- Then investor gives Rs. 500,000 for 20%
- If failed, no deal

---

### 7. CONVERTIBLE_NOTE
**Best for:** Bridge financing, startup funding rounds  
**Investor gets:** Debt that converts to equity later  
**Entrepreneur gives:** IOU + future equity at discount  
**Payment:** Interest until conversion  

**Example:**
```json
{
  "deal_structure": "convertible_note",
  "investment_amount": 300000,
  "is_convertible": true,
  "interest_rate_note": 5,
  "conversion_discount": 20,
  "maturity_date": "2026-12-31",
  "valuation_cap": 5000000
}
```

**Translation:**
- Rs. 300,000 loan at 5% interest
- Converts to equity at next funding round
- Investor gets 20% discount
- Max valuation for conversion: Rs. 5M

---

### 8. REVENUE_SHARE
**Best for:** Service businesses, recurring revenue  
**Investor gets:** % of monthly revenue  
**Entrepreneur gives:** No equity, just revenue share  
**Payment:** Monthly % of revenue  

**Example:**
```json
{
  "deal_structure": "revenue_share",
  "investment_amount": 200000,
  "royalty_percentage": 10,
  "royalty_cap": 400000
}
```

**Translation:**
- Rs. 200,000 investment
- Investor gets 10% of monthly revenue
- Until total of Rs. 400,000 paid
- Keep 100% ownership

---

### 9. SYNDICATE
**Best for:** Large deals, need multiple expertise areas  
**Investor gets:** Split equity with co-investors  
**Entrepreneur gives:** Equity divided among investors  
**Payment:** None (equity deal)  

**Example:**
```json
{
  "deal_structure": "syndicate",
  "investment_amount": 1000000,
  "equity_requested": 25,
  "is_syndicate": true,
  "lead_investor_id": "uuid-123",
  "co_investor_ids": ["uuid-456", "uuid-789"],
  "investor_split": {
    "uuid-123": 15,
    "uuid-456": 6,
    "uuid-789": 4
  }
}
```

**Translation:**
- Rs. 1M total investment
- 25% equity total
- Lead investor: 15%
- Co-investor 1: 6%
- Co-investor 2: 4%

---

## 🔍 Database Tables by Deal Type

| Deal Type | Main Table | Tracking Tables |
|-----------|------------|-----------------|
| straight_equity | investments | investment_snapshots, investment_exits |
| royalty_only | investments | royalty_payments, investment_snapshots |
| equity_plus_royalty | investments | royalty_payments, investment_snapshots |
| line_of_credit | investments | loan_payments, investment_snapshots |
| licensing | investments | royalty_payments, investment_snapshots |
| contingent | investment_offers | deal_milestones, due_diligence_items |
| convertible_note | investments | investment_snapshots (until conversion) |
| revenue_share | investments | royalty_payments, investment_snapshots |
| syndicate | investments | investment_snapshots, investment_exits |

---

## 📊 Required Fields by Deal Type

### For ALL Deals:
```
✅ deal_structure
✅ investment_amount
✅ pitch_id
✅ investor_id
✅ entrepreneur_id
```

### STRAIGHT_EQUITY Additional:
```
✅ equity_requested
✅ valuation_proposed
```

### ROYALTY_ONLY Additional:
```
✅ royalty_per_unit OR royalty_percentage
⚠️ equity_requested = NULL
```

### EQUITY_PLUS_ROYALTY Additional:
```
✅ equity_requested
✅ royalty_per_unit OR royalty_percentage
✅ royalty_until_recoup OR royalty_cap
```

### LINE_OF_CREDIT Additional:
```
✅ equity_requested
✅ loan_amount
✅ interest_rate
✅ loan_term_months
```

### LICENSING Additional:
```
✅ licensing_fee
✅ licensing_royalty_percentage
✅ licensing_territory
✅ licensing_duration_years
⚠️ equity_requested = NULL
```

### CONTINGENT Additional:
```
✅ equity_requested (for after milestone)
✅ is_contingent = true
✅ contingency_conditions (JSONB)
✅ contingency_deadline
```

### SYNDICATE Additional:
```
✅ is_syndicate = true
✅ lead_investor_id
✅ co_investor_ids (UUID array)
✅ investor_split (JSONB)
```

---

## 🎬 Frontend UI Requirements

### Offer Creation Form:

```
Step 1: Choose Deal Structure
┌────────────────────────────────┐
│ ⚪ Straight Equity             │
│ ⚪ Royalty Only                │
│ ⚪ Equity + Royalty            │
│ ⚪ Line of Credit              │
│ ⚪ Licensing                   │
│ ⚪ Contingent                  │
│ ⚪ Convertible Note            │
│ ⚪ Revenue Share               │
│ ⚪ Syndicate                   │
└────────────────────────────────┘

Step 2: Fill Details (Dynamic based on Step 1)

Step 3: Add Terms & Conditions

Step 4: Review & Submit
```

---

## 🔔 Notification Triggers

### Royalty Deals:
- 📅 Monthly reminder to report sales
- ⏰ Payment due date approaching
- ✅ Payment received confirmation
- 🎯 Royalty cap reached notification

### Loan Deals:
- 📅 Payment due in 5 days
- ⚠️ Payment overdue
- ✅ Payment received
- 🎉 Loan paid off!

### Contingent Deals:
- 📊 Milestone progress updates (25%, 50%, 75%)
- ⏰ Deadline approaching
- ✅ Milestone achieved!
- ❌ Milestone failed
- 💰 Investment released

### All Deals:
- 📧 New offer received
- 🔄 Counter offer made
- ✅ Offer accepted
- 📝 Due diligence item requested
- 🤝 Deal closed
- 📈 Performance snapshot available

---

## 🧪 Test Cases

### Test Case 1: Royalty Deal Payment
```
Given: Investment with royalty_per_unit = Rs. 50
When: Entrepreneur reports 100 units sold
Then: 
  - Create royalty_payment record
  - Amount = Rs. 5,000
  - Status = 'pending'
  - Send notification to entrepreneur
  - Update investment.total_royalty_paid
```

### Test Case 2: Milestone Achievement
```
Given: Contingent deal with sales target Rs. 1M
When: Entrepreneur reports Rs. 1.2M in sales
Then:
  - Update milestone status = 'achieved'
  - Trigger investor verification
  - After verification, release investment
  - Create investment record
  - Send success notifications
```

### Test Case 3: Loan Payment Late
```
Given: Loan payment due on Oct 1
When: Oct 3 arrives without payment
Then:
  - Update payment_status = 'late'
  - Calculate late_fee
  - Send urgent notification
  - Update days_late counter
  - Alert investor
```

---

## 📈 Analytics Queries

### Deal Structure Distribution:
```sql
SELECT 
    deal_structure,
    COUNT(*) as count,
    AVG(investment_amount) as avg_investment,
    SUM(investment_amount) as total_investment
FROM investments
GROUP BY deal_structure
ORDER BY count DESC;
```

### ROI by Deal Type:
```sql
SELECT 
    deal_structure,
    AVG(roi_percentage) as avg_roi,
    MAX(roi_percentage) as max_roi,
    COUNT(*) as deal_count
FROM investments
WHERE status = 'exited'
GROUP BY deal_structure
ORDER BY avg_roi DESC;
```

### Payment Performance:
```sql
SELECT 
    payment_status,
    COUNT(*) as count,
    AVG(days_late) as avg_days_late
FROM loan_payments
WHERE payment_status IN ('late', 'missed')
GROUP BY payment_status;
```

---

## 🚨 Edge Cases to Handle

### 1. Royalty Cap Reached
```javascript
if (cumulative_royalty_paid >= royalty_cap) {
    if (perpetual_royalty_amount > 0) {
        // Switch to perpetual amount
        royalty_rate = perpetual_royalty_amount;
    } else {
        // Stop royalty payments
        investment.status = 'royalty_completed';
    }
}
```

### 2. Loan Default
```javascript
if (missed_payments_count >= 3) {
    // Trigger default process
    investment.loan_status = 'defaulted';
    notify_legal_team();
    offer_restructuring_option();
}
```

### 3. Milestone Deadline Passed
```javascript
if (today > contingency_deadline && !contingency_met) {
    offer.status = 'expired';
    milestone.status = 'failed';
    notify_both_parties();
}
```

### 4. Syndicate Investor Withdrawal
```javascript
if (co_investor_withdraws_before_close) {
    // Remove from co_investor_ids
    // Recalculate investor_split
    // Notify lead investor
    // Offer to other investors
}
```

---

## 📚 API Endpoints Needed

### Offers:
- `POST /api/offers` - Create offer (with deal structure)
- `GET /api/offers/:id` - Get offer details
- `PUT /api/offers/:id/counter` - Counter offer
- `POST /api/offers/:id/accept` - Accept offer

### Payments:
- `POST /api/royalty-payments` - Record royalty payment
- `GET /api/royalty-payments/:investment_id` - Get payment history
- `POST /api/loan-payments` - Record loan payment
- `GET /api/loan-payments/:investment_id/schedule` - Get payment schedule

### Milestones:
- `POST /api/milestones` - Create milestone
- `PUT /api/milestones/:id/verify` - Mark achieved
- `GET /api/milestones/:offer_id` - Get all milestones

### Analytics:
- `GET /api/investments/:id/snapshots` - Performance over time
- `GET /api/investments/:id/roi` - Calculate current ROI
- `GET /api/portfolio/summary` - Portfolio overview

---

## ✅ Implementation Checklist

Backend:
- [ ] Update API to accept deal_structure
- [ ] Validate required fields per deal type
- [ ] Implement payment tracking endpoints
- [ ] Build milestone management system
- [ ] Create scheduled jobs for reminders
- [ ] Add notification triggers

Frontend:
- [ ] Build dynamic offer form
- [ ] Create deal structure selector
- [ ] Implement payment tracking UI
- [ ] Build milestone progress tracker
- [ ] Design negotiation chat interface
- [ ] Add analytics dashboard

Testing:
- [ ] Unit tests for each deal type
- [ ] Integration tests for workflows
- [ ] Payment calculation tests
- [ ] Milestone achievement tests
- [ ] Edge case handling tests

---

**Ready to build the most flexible investment platform! 🚀**

*Last Updated: October 1, 2025*
