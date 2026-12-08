declare @Input varchar(max) =
'0123
1234
8765
9876'
drop table if exists #Input

select row_number() over(order by r.ordinal, c.[value]) ID, c.[value] X, r.ordinal Y, cast(substring(r.[value], c.[value], 1) as int) Val
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply generate_series(cast(1 as int), cast(len(r.[value]) as int), 1) c

create unique clustered index IX_#Input on #Input(X, Y)

;with rec as
	(select ID StartID, ID, X, Y, Val
		from #Input
		where Val = 0
		union all
		select r.StartID, i.ID, i.X, i.Y, i.Val
		from rec r
			inner join #Input i on i.Val = r.Val + 1
								and ((i.X = r.X + 1 and i.Y = r.Y)
								or (i.X = r.X - 1 and i.Y = r.Y)
								or (i.X = r.X and i.Y = r.Y + 1)
								or (i.X = r.X and i.Y = r.Y - 1)
								)
	)
select count(distinct concat(StartID, '.', ID)) Answer1
	, count(*) Answer2
from rec
where Val = 9