Subscription Payment
The Subscription Payment contract provides a decentralized, automated recurring payment system for on-chain services, memberships, or SaaS-like models.
Users can subscribe to a plan, and the system handles scheduled payments using block-based intervals, ensuring trustless and transparent renewals without third-party involvement.

Features
Create subscription plans with customizable price and duration
Enable users to subscribe, renew, or cancel at will
Automated charge handling based on block intervals
Supports both STX and SIP-010 token payments
Transparent and verifiable payment flow on-chain
Events emitted for all lifecycle actions

Technical Overview
Language: Clarity
Purpose: Enable trustless, recurring, and automated payments on Stacks
Use Cases: Streaming services, DAOs, SaaS billing, on-chain memberships

Example Flow
Step 1: Merchant creates a plan
(contract-call? .subscription-payment create-plan u1000000 u500 "STX")
Step 2: User subscribes
(contract-call? .subscription-payment subscribe u1)
Step 3: After interval passes, merchant calls
(contract-call? .subscription-payment collect u1 tx-sender)
Step 4: System transfers next payment automatically
