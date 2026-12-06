# Runner: every two hours

Run by the "دأب: سطور Claude" cloud scheduled task. Three queues, in order.
If all are empty, stop at once and reply only "nothing to do".

## A. Review requests (the Week screen's "خلّي Claude يراجع أسبوعك")
  select id, user_id, week_start from ai_requests where kind = 'weekly_review' and status = 'pending' order by created_at limit 10;
For each row, follow `weekly-review.md` with that user_id and week_start,
then close the request:
  update ai_requests set status = '<done, or skipped if the week was already reviewed>', done_at = now() where id = '<id>';

## B. Free-text lines
Follow `entry-inbox.md`.

## C. Questions ("اسأل دأب")
Follow `answer.md`.

## Finish
One line: how many reviews were written, lines read and questions answered. No
user text, ids or other personal data.
