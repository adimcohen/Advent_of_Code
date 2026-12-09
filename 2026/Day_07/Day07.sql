create or alter function fn_AOC_2026_Day_06_FindPoint(@Locations varchar(max),
														@Point varchar(100)) returns table
as
return select cast(json_value([value], '$.x') as bigint) x
			, cast(json_value([value], '$.y') as bigint) y
		from openjson(concat('[', @Locations, ']'))
		where json_value([value], '$.p') = @Point
GO
create or alter function fn_AOC_2026_Day_06_TransformMatrix(@Matrix varchar(max),
															@ID int) returns table
as
return with Matrix as
			(select cast([key] as int) ordinal, [value] Rw
				from openjson(@Matrix) j
			)
			, c as
			(select Rw
				from Matrix
				where ordinal = @ID - 1
			)
			, Transform as
			(select ordinal, cast(isnull(mr.Rw, t.Rw) as varchar(max)) Rw
				from c
					cross join Matrix t
					cross apply (select min(p.[key]) PivotCol
									from openjson(c.Rw) p
								) p
					cross apply (select cast(json_value(t.Rw, concat('$.', PivotCol)) as decimal(35, 5)) / cast(json_value(c.Rw, concat('$.', PivotCol)) as decimal(35, 5)) Factor) f
					outer apply (select concat('{', string_agg(cast(concat('"', isnull(mr.[key], tr.[key]) collate database_default, '":', r.result) as varchar(max)), ','), '}') rw
									from openjson(c.Rw) mr
										full outer join openjson(t.Rw) tr on tr.[key] = mr.[key]
										cross apply (select cast(isnull(isnull(cast(tr.[value] as decimal(35, 5)), 0) - Factor * cast(mr.[value] as decimal(35, 5)), tr.[value]) as decimal(35, 5)) result) r
									where t.Rw like concat('%"', PivotCol, '"%')
										and t.Rw != c.Rw
										and (r.result != 0
											or mr.[key] in ('~x', '~y')
											)
									having count(*) > 0
								) mr
				where PivotCol not like '~%'
			)
		select concat('[', string_agg(replace(Rw, '.00000', '.0'), ',') within group (order by ordinal), ']') NewMatrix
		from Transform
		where Rw is not null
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

select ordinal, v1.*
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

drop table if exists #Matrix

select cast(ordinal as int) ID, cast(replace(rw, '+', '') as varchar(max)) rw
into #Matrix
from #Input
	outer apply (select concat('{"', i1, '": 1.0, "~x": ', i3, ', "~y": ', i4, '}') rw
					where i2 = 'at'
					union all
					select concat('{"', i1, '": 2.0, "', i3, '": -1, "', i4, '": -1, "~x": 0, "~y": 0}') rw
					where i2 = 'between'
					union all
					select concat('{"', i1, '": 1.0, "', i4, '": -1, "~x": ', i2, ', "~y": ', i3, '}') rw
					where i2 not in ('at', 'between')
				) p
drop table if exists ##Matrix
select *
into ##Matrix
from #Matrix

;with m as
	(select count(*) MaxID
		from #Matrix
	)
	, rec as
	(select cast(0 as int) LastID, concat('[', string_agg(rw, ',') within group (order by ID), ']') Matrix
		from #Matrix
		union all
		select ID LastID, NewMatrix Matrix
		from rec
			cross apply (select LastID + 1 ID) n
			cross apply fn_AOC_2026_Day_06_TransformMatrix(Matrix, ID)
		where LastID < (select MaxID
							from m
						)
	)
	, Final as
	(select top 1 *
		from rec
		order by LastID desc
	)
	, i as
	(select [value] TheX
		from Final
			cross apply openjson(Matrix)
		where [value] like '%"X"%'
	)
select concat(cast(x/coo as bigint), ',', cast(y/coo as bigint)) Answer2
from i
	cross apply (select cast(json_value(TheX, '$.X') as decimal(35, 5)) coo
					, cast(json_value(TheX, '$."~x"') as decimal(35, 5)) x
					, cast(json_value(TheX, '$."~y"') as decimal(35, 5)) y
				) p
option (maxrecursion 32767)