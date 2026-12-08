create or alter function fn_AOC_2024_Day24_CalcWires(@Stat varchar(max)) returns table
as
return with Gates as
			(select p.*
				from openjson(@Stat)
					cross apply (select json_value([value], '$.w1') Wire1
									, json_value([value], '$.w2') Wire2
									, json_value([value], '$.w3') Wire3
									, json_value([value], '$.o') Op
									, cast(json_value([value], '$.v1') as int) v1
									, cast(json_value([value], '$.v2') as int) v2
									, cast(json_value([value], '$.v3') as int) v3
								) p
			)
			, NewVal as
			(select Wire1, Op, Wire2, a.Wire3
					, isnull(v1, iif(Wire1 = b.Wire3, b.v3, null)) v1
					, isnull(v2, iif(Wire2 = b.Wire3, b.v3, null)) v2
					, a.v3
				from Gates a
					outer apply (select top 1 b.Wire3, b.v3
									from Gates b
									where b.v3 is not null
										and ((b.Wire3 = a.Wire1 and a.v1 is null)
											or (b.Wire3 = a.Wire2 and a.v2 is null)
											)
								) b
			)
			, Calc as
			(select Wire1, Op, Wire2, Wire3, v1, v2
					, isnull(v3, iif(v1 + v2 is not null
									, case Op
										when 'AND' then v1 & v2
											when 'OR' then v1 | v2
											when 'XOR' then v1 ^ v2
										end
									, null
									)) v3
				from NewVal
			)
		select '[' + string_agg(cast(
					concat('{"w1":"', Wire1
					, '","o":"', Op
					, '","w2":"', Wire2
					, '","w3":"', Wire3
					, '"', isnull(',"v1":' + cast(v1 as char(1)), '')
					, isnull(',"v2":' + cast(v2 as char(1)), '')
					, isnull(',"v3":' + cast(v3 as char(1)), ''), '}')
					as varchar(max)), ',') + ']' Stat, min(iif(Wire3 like 'z%', isnull(v3, -1), 0)) MinZ
		from Calc
GO
declare @Input varchar(max) =
'x00: 1
x01: 1
x02: 1
y00: 0
y01: 1
y02: 0

x00 AND y00 -> z00
x01 XOR y01 -> z01
x02 OR y02 -> z02'

drop table if exists #Startup
drop table if exists #Gates
drop table if exists #rec

;with i as
	(select '[' + string_agg(cast('{"' + replace([value], ':', '":') + '}' as varchar(max)), ',') + ']' js
		from string_split(replace(left(@Input, charindex(concat(char(13), char(10), char(13), char(10)), @Input, 1) - 1), char(10), ''), char(13)) r
	)
select b.[key] collate database_default Wire, cast(b.[value] as int) Val
into #Startup
from i
	cross apply openjson(js) a
	cross apply openjson([value]) b

select parsename(rw, 4) Wire1, parsename(rw, 3) Op, parsename(rw, 2) Wire2, parsename(rw, 1) Wire3
into #Gates
from string_split(replace(replace(substring(@Input, charindex(concat(char(13), char(10), char(13), char(10)), @Input, 1) + 4, len(@Input)), char(10), ''), char(10), ''), char(13), 1)
	cross apply (select replace(replace([value], ' ->', ''), ' ', '.') rw) r

;with rec as
	(select cast(
			(select Wire1 w1, Op o, Wire2 w2, Wire3 w3, w1.Val v1, w2.Val v2, w3.Val v3
				from #Gates
					left join #Startup w1 on w1.Wire = Wire1
					left join #Startup w2 on w2.Wire = Wire2
					left join #Startup w3 on w3.Wire = Wire3
				for json path
			) as varchar(max)) Stat, -1 MinZ, 0 Steps
		union all
		select n.Stat, n.MinZ, Steps + 1
		from rec r
			cross apply fn_AOC_2024_Day24_CalcWires(r.Stat) n
		where r.MinZ = -1
	)
select top 1 *
into #rec
from rec
order by Steps desc
option (maxrecursion 32767)

;with i as
	(select string_agg(v3, '') within group (order by Wire3 desc) Bin
		from #rec
			cross apply openjson(Stat)
			cross apply (select json_value([value], '$.w3') Wire3
							, cast(json_value([value], '$.v3') as int) v3
						) p
		where Wire3 like 'z%'
	)
select sum(cast(substring(Bin, len(Bin) - [value], 1) as bigint) * power(cast(2 as bigint), [value])) Answer1
from i
	cross apply generate_series(cast(len(Bin) as int) - 1, cast(0 as int), cast(-1 as int))

;with i as
	(select *, max(iif(Wire3 like 'z%', Wire3, null)) over() MaxZ
		from #Gates
	)
select string_agg(Wire3, ',') within group (order by Wire3)
from i
where (Wire3 like 'z%'
		and Wire3 != MaxZ
		and Op != 'XOR'
	)
	or
	(Op = 'XOR'
		and left(Wire1, 1) not in ('X', 'Y', 'Z')
		and left(Wire2, 1) not in ('X', 'Y', 'Z')
		and left(Wire3, 1) not in ('X', 'Y', 'Z')
	)
	or
	(Op = 'AND'
		and 'x00' not in (Wire1, Wire2)
		and exists (select *
					from #Gates g1
					where g1.Op != 'OR'
						and i.Wire3 in (g1.Wire1, g1.Wire2)
					)
	)
	or
	(Op = 'XOR'
		and exists (select *
					from #Gates g1
					where g1.Op = 'OR'
						and i.Wire3 in (g1.Wire1, g1.Wire2)
					)
	)