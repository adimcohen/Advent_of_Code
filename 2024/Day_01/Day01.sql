declare @Input varchar(max) =
'3   4
4   3
2   5
1   3
3   9
3   3'

drop table if exists #Input

select *
into #Input
from string_split(replace(@Input, char(10), ''), char(13))

;with a as
	(select cast(parsename(rw, 2) as int) l, cast(parsename(rw, 1) as int) r, rw
		from #Input
			cross apply (select replace([value], '  ', '.') rw) r
	)
	, lr as
		(select l, row_number() over(order by l) rnk
			from a
		)
	, rr as
		(select r, row_number() over(order by r) rnk
			from a
		)
select sum(abs(l - r)) Answer1
from lr
	inner join rr on rr.rnk = lr.rnk

;with a as
	(select cast(parsename(rw, 2) as int) l, cast(parsename(rw, 1) as int) r
		from #Input
			cross apply (select replace([value], '  ', '.') rw) r
	)
	, ll as
		(select l num
			from a
		)
	, rr as
		(select r num
			from a
		)
select sum(num * cnt) Answer2
from ll
	cross apply (select count(*) cnt
					from rr
					where rr.num = ll.num
				) r