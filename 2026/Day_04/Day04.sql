declare @Input varchar(max) =
'rro??
?g
?g???
??r?????
??g?
??
yy?v?o
???v
b?g??
?y??v?or
????r?o
??
?????
?r??v?r'

drop table if exists #Input
drop table if exists #Input1a
drop table if exists #Input1
drop table if exists #nums
drop table if exists #i1
drop table if exists #i2

select r.ordinal BarcodeID, c.[value] ordinal, substring(r.[value], c.[value], 1) Val, ln, UniqueColors
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply (select cast(len(r.[value]) as int) ln) l
	cross apply generate_series(cast(1 as int), ln) c
	cross apply (select count(distinct col.[value]) UniqueColors
					from (select 'roygbv' Colors) cl
						cross apply generate_series(cast(1 as int), cast(len(Colors) as int)) col
					where r.[value] like '%' + substring(Colors, col.[value], 1) + '%'
				) u

;with i1 as
	(select BarcodeID, ordinal, Val, ln
			, [value] PatternLength
			, ordinal%[value] Grp
		from #Input
			cross apply generate_series(1, ln)
		where [value] >= UniqueColors
	)
	, i2 as
	(select BarcodeID
			, PatternLength
			, Grp
		from i1
		group by BarcodeID
			, PatternLength
			, Grp
		having count(distinct nullif(Val, '?')) <= 1
	)
	, i3 as
	(select BarcodeID
			, PatternLength
		from i2
		group by BarcodeID, PatternLength
		having count(*) = PatternLength
	)
	, i4 as
	(select BarcodeID
			, PatternLength
			, row_number() over(partition by BarcodeID order by PatternLength) rn
		from i3
	)
select sum(PatternLength) Answer1
from i4
where rn = 1

select replace(replace(@Input, char(13), ''), char(10), '') Input
into #Input1a

select n.*
into #nums
from #Input1a
	cross apply generate_series(cast(1 as int), cast(len(Input) as int)) n

select c.[value] ordinal, substring(Input, c.[value], 1) Val, ln, 6 UniqueColors
into #Input1
from #Input1a r
	cross apply (select cast(len(Input) as int) ln) l
	cross join #nums c

select ordinal, Val, ln
	, [value] PatternLength
	, ordinal%[value] Grp
into #i1
from #Input1
	cross join #nums
where [value] >= UniqueColors
       
select PatternLength
	, Grp
into #i2
from #i1
group by PatternLength
	, Grp
having count(distinct nullif(Val, '?')) <= 1

;with i3 as
	(select PatternLength
		from #i2
		group by PatternLength
		having count(*) = PatternLength
	)
select min(PatternLength) Answer2
from i3