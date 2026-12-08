create or alter function fn_AOC_2026_Day_06_FindPoint(@Locations varchar(max),
														@Point varchar(100)) returns table
as
return select cast(json_value([value], '$.x') as bigint) x
			, cast(json_value([value], '$.y') as bigint) y
		from openjson(concat('[', @Locations, ']'))
		where json_value([value], '$.p') = @Point
GO
declare @Input varchar(max) =
'A is at 10606,13707
B is +17,-161 from A
C is -91,+60 from D
E is at 10379,13888
G is +0,-0 from H
SHOVEL is between F and C
F is at 9960,13817
D is between E and B'

drop table if exists #Input
drop table if exists #Route
drop table if exists #Route1

select v1.*
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1)
	cross apply (select replace(replace(replace(replace(replace(replace(replace([value], 'is between', 'between'), 'is at', 'at'), ' from ', ','), ' and ', ','), ' is ', ','), ' ', ','), ',', '.') Val) v
	cross apply (select parsename(Val, 4) i1
						, parsename(Val, 3) i2
						, parsename(Val, 2) i3
						, parsename(Val, 1) i4
				) v1

;with rec as
	(select *, 1 Step
		from #Input
		where i1 = 'SHOVEL'
		union all
		select i.*, Step + 1
		from rec r
			inner join #Input i on case r.i2
										when 'at' then 0
										when 'between' then iif(i.i1 in (r.i3, r.i4), 1, 0)
										else iif(r.i4 = i.i1, 1, 0)
									end = 1
	)
select *
into #Route
from rec

;with Instructions as
	(select *, row_number() over(order by Step desc) ID
		from #Route
		where i2 != 'at'
	)
	, rec as
	(select cast((select i1 p, cast(i3 as bigint) x, cast(i4 as bigint) y
					from #Route
					where i2 = 'at'
					for json path, without_array_wrapper
					) as varchar(max)) Locations
			, cast(0 as int) LastID
		union all
		select cast(concat(Locations, ','
					, iif(i.i2 = 'between'
						, (select i1 p, (f1.x + f2.x)/2 x, (f1.y + f2.y)/2 y
							from fn_AOC_2026_Day_06_FindPoint(r.Locations, i.i3) f1
								inner join fn_AOC_2026_Day_06_FindPoint(r.Locations, i.i4) f2 on 1 = 1
							for json path, without_array_wrapper
						)
						, (select i1 p, f.x + cast(i.i2 as bigint) x, f.y + cast(i.i3 as bigint) y
							from fn_AOC_2026_Day_06_FindPoint(r.Locations, i.i4) f
							for json path, without_array_wrapper
						)
					)) as varchar(max)) Locations
				, cast(ID as int) LastID
		from rec r
			inner join Instructions i on i.ID = r.LastID + 1
	)
	, Final as
	(select top 1 *
		from rec
		order by LastID desc
	)
select concat(x, ',', y) Answer1
from Final
	cross apply fn_AOC_2026_Day_06_FindPoint(Locations, 'SHOVEL')