declare @Input varchar(max) =
'#######
#######
#######
#######
#######
#######
#######'

drop table if exists #Input

select row_number() over(order by r.ordinal, c.[value]) rn, r.ordinal Rw, c.[value] Col, Val
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply generate_series(cast(1 as int), cast(len(r.[value]) as int)) c
	cross apply (select substring(r.[value], c.[value], 1) Val) v
where Val = '#'

select count(*) Answer1
from #Input i1
	inner join #Input i2 on i2.Rw = i1.Rw
						and i2.Col > i1.Col
	cross apply (select i2.Col - i1.Col diff) d
	inner join #Input i3 on i3.Col = i1.Col
						and i3.Rw > i1.Rw
						and i3.Rw - i1.Rw = diff
	inner join #Input i4 on i4.Col > i1.Col
						and i4.Rw > i1.Rw
						and i4.Rw - i1.Rw = diff
						and i4.Col - i1.Col = diff

select count(*) Answer2
from #Input i1
	inner join #Input i2 on i2.Col > i1.Col
						and i2.Rw >= i1.Rw
	cross apply (select abs(i2.Col - i1.Col) ColDiff
					, abs(i2.Rw - i1.Rw) RowDiff) d
	inner join #Input i3 on i3.Rw > i1.Rw
						and i3.Rw >= i2.Rw
						and i3.Col <= i2.Col
						and abs(i3.Col - i2.Col) = RowDiff
						and abs(i3.Rw - i2.Rw) = ColDiff
	inner join #Input i4 on i4.Rw > i1.Rw
						and i4.Col < i2.Col
						and i4.Rw <= i3.Rw
						and i4.Col < i3.Col
						and abs(i4.Col - i3.Col) = ColDiff
						and abs(i4.Rw - i3.Rw) = RowDiff
						and abs(i4.Col - i1.Col) = RowDiff
						and abs(i4.Rw - i1.Rw) = ColDiff