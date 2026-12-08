declare @Input varchar(max) =
'7 6 4 2 1
1 2 7 8 9
9 7 6 2 1
1 3 2 4 5
8 6 4 4 1
1 3 6 7 9'

drop table if exists #Input

select r.ordinal RowID, c.ordinal ColumnID, cast(c.[value] as int) ColVal, count(*) over(partition by r.ordinal) RowCnt
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply string_split([value], ' ', 1) c

;with a as
	(select i.RowID
		from #Input i
			inner join #Input i1 on i1.RowID = i.RowID
								and i1.ColumnID = i.ColumnID + 1
		where abs(i1.ColVal - i.ColVal) between 1 and 3
		group by i.RowID, i.RowCnt
		having count(*) = i.RowCnt - 1
			and min(i1.ColVal - i.ColVal) * max(i1.ColVal - i.ColVal) > 0
	)
select count(*) Answer1
from a

;with Input as
	(select RowID, RowCnt - 1 RowCnt, [value] MissingCol, row_number() over(partition by RowID, [value] order by ColumnID) ColumnID, ColVal
		from #Input
			cross apply generate_series(RowCnt, 1)
		where ColumnID != [value]
	)
	, a as
	(select i.RowID
		from #Input i
			inner join #Input i1 on i1.RowID = i.RowID
								and i1.ColumnID = i.ColumnID + 1
		where abs(i1.ColVal - i.ColVal) between 1 and 3
		group by i.RowID, i.RowCnt
		having count(*) = i.RowCnt - 1
			and min(i1.ColVal - i.ColVal) * max(i1.ColVal - i.ColVal) > 0
		union
		select i.RowID
		from Input i
			inner join Input i1 on i1.RowID = i.RowID
								and i1.MissingCol = i.MissingCol
								and i1.ColumnID = i.ColumnID + 1
		where abs(i1.ColVal - i.ColVal) between 1 and 3
		group by i.RowID, i.RowCnt, i.MissingCol
		having count(*) = i.RowCnt - 1
			and min(i1.ColVal - i.ColVal) * max(i1.ColVal - i.ColVal) > 0
	)
select count(*) Answer2
from a