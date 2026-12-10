create or alter function fn_AOC_2026_Day_09_FindSpots(@Map varchar(max)) returns table
as
return with i as
			(select cast(json_value([value], '$.Rw') as int) Rw
					, cast(json_value([value], '$.Col') as int) Col
					, json_value([value], '$.Val') Val
				from openjson(@Map)
			)
			, i1 as
			(select *
					, case Val
						when '|' then 1 | 2
						when '-' then 4 | 8
						when 'F' then 2 | 8
						when '7' then 2 | 4
						when 'L' then 1 | 8
						when 'J' then 1 | 4
						when '.' then 1 | 2 | 4 | 8
						else 0
					end Openings
				from i
			)
			, i2 as
			(select *
					, lag(Openings, 1, 0) over(partition by Col order by Rw) Up
					, lag(Openings, 1, 0) over(partition by Col order by Rw desc) Down
					, lag(Openings, 1, 0) over(partition by Rw order by Col) Lft
					, lag(Openings, 1, 0) over(partition by Rw order by Col desc) Rgt
				from i1
			)
		select cast(
				(select Rw, Col, isnull(NewTrace, Val) Val
				from i2
					outer apply (select case when Up & 2 = 0 and Lft & 8 = 0 and Rgt & 4 > 0 and Down & 1 > 0 then 'F'
											when Up & 2 = 0 and Rgt & 4 = 0 and Lft & 8 > 0 and Down & 1 > 0 then '7'
											when Down & 1 = 0 and Lft & 8 = 0 and Up & 2 > 0 and Rgt & 4 > 0 then 'L'
											when Down & 1 = 0 and Rgt & 4 = 0 and Up & 2 > 0 and Lft & 8 > 0 then 'J'
											--when Up & 2 = 0 and Down & 1 = 0 and Lft & 8 > 0 and Rgt & 4 > 0 and (Lft != 15 or Rgt != 15) then '-'
											--when Lft & 8 = 0 and Rgt & 4 = 0 and Up & 2 > 0 and Down & 1 > 0 and (Up != 15 or Down != 15) then '|'
											when Up & 2 = 0 and Down & 1 = 0 and Lft & 8 > 0 and Rgt & 4 > 0 then '-'
											when Lft & 8 = 0 and Rgt & 4 = 0 and Up & 2 > 0 and Down & 1 > 0 then '|'
											when Rgt & 4 > 0 and Down & 1 > 0 and 15 not in (Rgt, Down) then 'F'
											when Lft & 8 > 0 and Down & 1 > 0 and 15 not in (Lft, Down) then '7'
											when Rgt & 4 > 0 and Up & 2 > 0 and 15 not in (Rgt, Up) then 'L'
											when Lft & 8 > 0 and Up & 2 > 0 and 15 not in (Lft, Up) then 'J'
											when Lft & 8 > 0 and Rgt & 4 > 0 and 15 not in (Lft, Rgt) then '-'
											when Up & 2 > 0 and Down & 1 > 0 and 15 not in (Up, Down) then '|'
											when Lft & 8 > 0 and Rgt & 4 > 0 and Up = 0 and Down = 0 then '-'
											when Up & 2 > 0 and Down & 1 > 0 and Lft = 0 and Rgt = 0 then '|'
										end NewTrace
									where Val = '.'
						) n
				order by Rw, Col
				for json path
				) as varchar(max)) NewMap
GO
declare @Input varchar(max) =
'..........
.|.F..|...
..|....-..
...L.F-..J
L...#...-.
.....-...|
..7#L..|..
|.........
..||..-.-.
..........'

drop table if exists #Input

select r.ordinal Rw, c.[value] Col, substring(r.[value], c.[value], 1) Val
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply generate_series(cast(1 as int), cast(len(r.[value]) as int)) c

;with rec as
	(select cast((select Rw, Col, Val
				from #Input
				order by Rw, Col
				for json path
			) as varchar(max)) Map, 0 Steps
		union all
		select NewMap Map, Steps + 1 Steps
		from rec
			cross apply fn_AOC_2026_Day_09_FindSpots(Map)
		where NewMap != Map
	)
	, Final as
	(select top 1 *
		from rec
		order by Steps desc
	)
select sum(cast(Cost as bigint) *(Rw + (Col - 1)*1000)) Answer1
from Final
	cross apply openjson(Map)
	cross apply (select cast(json_value([value], '$.Rw') as bigint) Rw
						, cast(json_value([value], '$.Col') as bigint) Col
						, json_value([value], '$.Val') Val
				) p
	inner join (values('|', 2)
					, ('-', 3)
					, ('F', 5)
					, ('7', 7)
					, ('L', 11)
					, ('J', 13)
				) t(Trace, Cost) on Trace = Val
where Val not in ('.', '#')
option (maxrecursion 32767)