drop table if exists AOC_2026_Day_04_Input
create table AOC_2026_Day_04_Input(rn int,
									Operation varchar(4),
									Val1 int,
									Val2 int,
									FullOp varchar(100)
									)
GO
create or alter function fn_AOC_2026_Day_04_Oct(@DecimalInput bigint) returns table
as
return select iif(@DecimalInput = 0
					, 0
					, cast(string_agg(cast((@DecimalInput / power(cast(8 as bigint), value)) % 8 as varchar(1)), '') within group (order by value desc) as int)
					) Oct
		from generate_series(0, cast(floor(log(nullif(@DecimalInput, 0), 8)) as int))
GO
create or alter function fn_AOC_2026_Day_04_Step2(@History varchar(max),
													@Latest varchar(max)) returns table
as
return select concat(@History, string_agg(cast(NewVal as varchar(max)), ','), ',') NewHistory
			, string_agg(cast(NewVal as varchar(max)), ',') NewLatest
		from (select distinct NewVal
				from string_split(@Latest, ',')
					cross join AOC_2026_Day_04_Input
					cross apply (select case Operation
											when '*' then [value] * Val1
											when '/' then [value] / Val1
											when '->' then replace([value], Val1, Val2)
											when 'oct' then (select Oct from fn_AOC_2026_Day_04_Oct([value]))
											when 'bksp' then [value]/10
											when '' then [value]*10 + Val1
										end NewVal
								) n
				where not ([value] < 10 and Operation = 'bksp')
					and NewVal < 10000
					and @History not like concat('%,', NewVal, ',%')
			) t
		having count(*) > 0
GO
declare @Input varchar(max) =
'[9] [*9] [/2] [1->9] [oct] [bksp]'

insert into AOC_2026_Day_04_Input
select row_number() over(order by (select 1)) rn, o.*, [value] FullOp
from openjson('[' + replace(replace(replace(@Input, '[', '"'), ']', '"'), ' ', ',') + ']')
	cross apply (select '*' Operation
						, cast(replace([value], '*', '') as int) Val1
						, cast(null as int) Val2
					where [value] like '*%'
					union all
					select '/' Operation
						, cast(replace([value], '/', '') as int) Val1
						, cast(null as int) Val2
					where [value] like '/%'
					union all
					select '->' Operation
						, cast(parsename(v1, 2) as int) Val1
						, cast(parsename(v1, 1) as int) Val2
					from (select replace([value], '->', '.') v1) v
					where [value] like '%->%'
					union all
					select 'oct' Operation
						, cast(null as int) Val1
						, cast(null as int) Val2
					where [value] = 'oct'
					union all
					select 'bksp' Operation
						, cast(null as int) Val1
						, cast(null as int) Val2
					where [value] = 'bksp'
					union all
					select '' Operation
						, cast([value] as int) Val1
						, cast(null as int) Val2
					where isnumeric([value]) = 1
				) o

;with rec as
	(select 1 Steps
			, isnull(Val2, Val1) Val
		from AOC_2026_Day_04_Input
		where Operation = ''
			or (Operation like '->'
				and Val1 = 0
				)
		union all
		select Steps + 1
				, case Operation
					when '*' then Val * Val1
					when '/' then Val / Val1
					when '->' then replace(Val, Val1, Val2)
					when 'oct' then (select Oct from fn_AOC_2026_Day_04_Oct(Val))
					when 'bksp' then Val/10
					when '' then Val*10 + Val1
				end Val
		from rec
			inner join AOC_2026_Day_04_Input on 1 = 1
		where Steps < 3
			and not (Val < 10 and Operation = 'bksp')
	)
select sum(distinct Val) Answer1
from rec
option (maxrecursion 32676)

;with rec as
	(select 1 Steps
			, cast(Val as varchar(max)) Latest
			, cast(concat(',', Val, ',') as varchar(max)) History
		from AOC_2026_Day_04_Input
			cross apply (select isnull(Val2, Val1) Val) v
		where Operation = ''
			or (Operation like '->'
				and Val1 = 0
				)
		union all
		select Steps + 1
				, NewLatest Latest
				, NewHistory History
		from rec
			cross apply fn_AOC_2026_Day_04_Step2(History, Latest)
	)
, final as
	(select top 1 History
		from rec
		order by steps desc
	)
select sum(cast([value] as bigint)) Answer2
from final
	cross apply string_split(History, ',')
where [value] != ''
option (maxrecursion 32676)