# Job engine: design note

Written before coding, December 2026. The user asked to co-design this part, and later asked
for the work to go on without stopping for approvals. The choices below were therefore made
by Claude. The section "Easy to change" lists the ones worth a second look.

## Goals

1. A catalogue can be stopped at any moment (closed laptop, lost connection, crash) and
   continues later without repeating work or paying twice.
2. One problem never stops the other jobs.
3. Quota is visible before and while spending it.
4. Few functions, and names that say what they do.

## Words

- **Task**: the parameters of one product (one indicator), as before.
- **Job**: one calculation. Tasks that differ only in the severity indicator share a job,
  because the indicators come from the same images.
- **Batch**: fires of a job that are exported together, grouped by location. Each fire keeps
  its own ignition date.

## Where things are kept

Everything is in the project folder (`projectDir`):

| What | Where |
|---|---|
| Jobs, batches, fires, products, log | `severus.sqlite` |
| Files of batches, until the job ends | `work/` |
| Products and metadata | `products/` |

Each job keeps a copy of the settings that change its result (masks, projection, dataset), so
changing the project settings later does not mix two methods in one product. Account and
storage settings always come from the current session.

## States

    waiting -> ready -> running -> done
                          |-> failed      (sev_job_retry)
                          |-> cancelled   (sev_job_retry)

`waiting` is for jobs with open time windows: they start by themselves when the window of the
last fire has ended. `provisional = TRUE` runs them earlier and says so in the metadata.

Stages of a running job: `prepare` (list fires, make batches), `export`, `download`, `merge`,
`metadata`. Stages of a batch: `ready`, `submitting`, `submitted`, `exported`, `downloaded`,
`failed`, `cancelled`.

## Never paying twice

A batch gets its name and a request number in the database **before** it is sent. If R stops
between sending and saving the answer, the next run looks for that name in Earth Engine and
continues with it. If it is not there, it is sent again with the same name and request number.
If the first one had arrived after all, Google refuses the second ("A different Operation was
already started with the given request_id", tested on 23 December 2026), and the next pass finds
the first by name.

A batch that failed is a new export, with another name (`_T2`) and number. A job that starts
again from the list of fires gets a new `jobUID`, so it can never find the exports of before.
When a job is cancelled, the state of its exports is read, and those that had already ended are
kept. If the state is not known, or the export is still running, a retry asks Earth Engine again
(`STOPPING`) and sends the batch only if the export was really cancelled.

## One pass

`sev_job_sync()` moves every job as far as it can go without waiting, and returns.
`sev_job_run()` repeats it until all jobs end. There is no separate "resume": running again
always continues.

Only one session at a time can run the jobs of a project (file lock, released by the system
if R crashes). Other sessions can still list, add and cancel.

## Failures

- Downloads and lost connections: tried again up to 3 times.
- "Too complex", memory and time limits: the batch is split in two, and only that batch is
  repeated.
- Other Earth Engine errors: tried once more, then the job is marked as failed, with the
  message. The other jobs go on.

## Quota

- Cost of each export is saved from Earth Engine.
- Before sending a batch: month's use + expected cost of what is running + this batch. Over
  the limit, nothing more is sent and the jobs stay ready.
- Warnings at 50, 80 and 100% of `eecuQuota`.
- Expected cost: general cost per fire, plus a small part for the area, corrected with past
  jobs of the same satellite when there are any. In the large test, cost per fire changed by
  5 times between batches, and cost per hectare by 57 times.

## Easy to change

| Choice | Alternative |
|---|---|
| Overlapping fires: the most recent is kept | Keep the first, or the highest severity |
| Up to 50 fires and 150 km per batch | `batchFires`, `batchWidth` in the settings |
| Another number of batches, or one | `batches` in the settings, or the Plan page of the app |
| 5 exports at a time | `maxActive` |
| Files stay in Google Drive after the job | `removeRemote = TRUE` |
| Jobs wait until all time windows have ended | `provisional = TRUE` |
| The CSV task table is replaced by the database | `sev_job_export()` and `sev_job_import()` use CSV |
