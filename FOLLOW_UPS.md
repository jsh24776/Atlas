# Follow-ups

## Pending sessions when reassigning a client

Today, reassigning a client changes `assignedCoachId` without moving or
cancelling that client's existing schedules. Coaches can read their own
schedules, so the newly assigned coach's session count and bulk-save preflight
do not include pending sessions owned by the former coach. This can let the
new coach schedule more sessions than the client's remaining package balance
would otherwise permit.

Smallest safe fix: block admin reassignment while the client has pending or
in-progress sessions. Show the number of affected sessions and ask the admin to
cancel or otherwise resolve them before reassignment. The admin can perform
this check because admins can read schedules for their gym.
