drop table if exists AOC_2024_Day16_Map

create table AOC_2024_Day16_Map
	(r int,
	c int,
	Symbol char(1),
	ID int
	)
create unique clustered index IX_AOC_2024_Day16_Map on AOC_2024_Day16_Map(r, c)
create unique index IX_AOC_2024_Day16_Map1 on AOC_2024_Day16_Map(ID) include(r, c, Symbol)
GO
create or alter function fn_AOC_2024_Day16_Step(@CurrentPoints varchar(max)
												, @Costs varchar(max)
												) returns table
as
return with Costs as
			(select ordinal PointID, [value] BestCost
				from string_split(@Costs, ',', 1)
			)
			, Trips as
			(select d.ID, d.r, d.c, d.Symbol, NewDir Dir, NewCost Cost, row_number() over(partition by d.ID order by NewCost) rn
				from string_split(@CurrentPoints, ',') c
					cross apply (select cast(parsename(c.[value], 4) as int) r
										, cast(parsename(c.[value], 3) as int) c
										, parsename(c.[value], 2) Dir
										, cast(parsename(c.[value], 1) as bigint) TripCost
								) s
					inner join AOC_2024_Day16_Map d on (d.r = s.r and d.c in (s.c - 1, s.c + 1))
													or (d.c = s.c and d.r in (s.r - 1, s.r + 1))
					cross apply (select case when d.c = s.c - 1 then '<'
											when d.c = s.c + 1 then '>'
											when d.r = s.r - 1 then '^'
											when d.r = s.r + 1 then 'v'
										end NewDir) n
					cross apply (select TripCost + 1 + iif(Dir != NewDir, 1000, 0) NewCost) t

			)
			, BestTrips as
			(select *
				from Trips
				where rn = 1
			)
		select string_agg(cast(NewBestCost as varchar(max)), ',') within group (order by PointID) Costs, string_agg(cast(CurrentPoint as varchar(max)), ',') CurrentPoints
		from Costs
			left join BestTrips on PointID = ID
								and (BestCost = ''
									or cast(BestCost as bigint) > Cost
									)
			cross apply (select isnull(cast(Cost as varchar(10)), BestCost) NewBestCost, cast(iif(Symbol = 'E', null, nullif(concat(r, '.', c, '.', Dir, '.', Cost), '...')) as varchar(max)) CurrentPoint) n
GO
create or alter function fn_AOC_2024_Day16_Step2(@Trips varchar(max)
												, @Costs varchar(max)
												, @MaxCost int
												) returns table
as
return with Costs as
			(select ID, Dir, Cost
				from string_split(@Costs, ',')
					cross apply (select cast(parsename([value], 3) as int) ID
										, parsename([value], 2) Dir
										, cast(parsename([value], 1) as int) Cost
								) p
			)
			select concat(cast('[' as varchar(max)), string_agg(cast(LastPoint as varchar(max)), ','), ']') Trips
					, max(IsActiveRoute) HasActiveTrips
					, cast(concat(@Costs, string_agg(cast(NewBestCost as varchar(max)), ','), ',') as varchar(max)) Costs
			from (select isnull(d.ID, s.ID) ID, NewDir, NewRt, t2.IsActiveRoute, min(NewBestCost) NewBestCost, min(isnull(NewCost, Cost)) Cost
					from openjson(@Trips)
						cross apply (select cast(json_value([value], '$.i') as int) ID
											, json_value([value], '$.d') Dir
											, cast(json_value([value], '$.o') as int) Cost
											, json_value([value], '$.t') Rt
											, cast(json_value([value], '$.a') as int) IsActiveRoute
									) p
				inner join AOC_2024_Day16_Map s on s.ID = p.ID
				left join AOC_2024_Day16_Map d with (forceseek) on p.IsActiveRoute = 1
																and ((d.r = s.r and d.c in (s.c - 1, s.c + 1))
																	or (d.c = s.c and d.r in (s.r - 1, s.r + 1))
																	)
				cross apply (select case when d.c = s.c - 1 then '<'
										when d.c = s.c + 1 then '>'
										when d.r = s.r - 1 then '^'
										when d.r = s.r + 1 then 'v'
									end NewDir) n
				cross apply (select Cost + 1 + iif(Dir != NewDir, 1000, 0) NewCost
									, cast(d.ID as varchar(10)) Rt1
							) t
				outer apply (select top 1 c.Cost BestCost
								from Costs c
								where c.ID = d.ID
									and c.Dir = NewDir
								order by c.Cost
							) c
				cross apply (select iif(p.IsActiveRoute = 0 or d.Symbol = 'E', 0, 1) IsActiveRoute
								, iif(Rt1 is null, Rt, concat(Rt, Rt1, ',')) NewRt
								, iif(BestCost is null or Cost < BestCost, concat(d.ID, '.', NewDir, '.', NewCost), null) NewBestCost
							) t2
			where p.IsActiveRoute = 0
				or (NewCost <= @MaxCost
					and Rt not like '%,' + Rt1 + ',%'
					and (BestCost is null
						or BestCost >= NewCost
						)
					)
			group by isnull(d.ID, s.ID), NewDir, NewRt, t2.IsActiveRoute
		) t
			cross apply (select cast(concat('{'
										, '"i":', ID
										, ',"d":"', NewDir, '"'
										, ',"o":', Cost
										, ',"t":"', NewRt, '"'
										, ',"a":', IsActiveRoute
										, '}') as varchar(max)) LastPoint
						) t1
GO
create or alter function fn_AOC_2024_Day16_ConsolidateCost(@Costs varchar(max)
															) returns table
as
return with Best as
			(select concat(ID, '.', Dir, '.', min(p.Cost)) BestCost
				from string_split(@Costs, ',')
					cross apply (select cast(parsename([value], 3) as int) ID
										, parsename([value], 2) Dir
										, cast(parsename([value], 1) as int) Cost
								) p
				where ID is not null
				group by ID, Dir
			)
		select string_agg(cast(BestCost as varchar(max)), ',') Costs
		from Best
GO
declare @Input varchar(max) =
'###############
#.......#....E#
#.#.###.#.###.#
#.....#.#...#.#
#.###.#####.#.#
#.#.#.......#.#
#.#.#####.###.#
#...........#.#
###.#.#####.#.#
#...#.....#.#.#
#.#.#.###.#.#.#
#.....#...#.#.#
#.###.#.#.#.#.#
#S..#.....#...#
###############'

drop table if exists #Costs
drop table if exists #Routes

insert into AOC_2024_Day16_Map
select r.ordinal - 1 r, c.[value] - 1 c, cast(substring(r.[value], c.[value], 1) as char(1)) Symbol, row_number() over(order by r.ordinal, c.[value]) ID
from string_split(replace(@Input, char(10), ''), char(13), 1) r
	cross apply generate_series(cast(1 as int), cast(len(r.[value]) as int), cast(1 as int)) c
	cross apply (select substring(r.[value], c.[value], 1) Symbol) s
where Symbol != '#'

alter index all on AOC_2024_Day16_Map rebuild

;with rec as
	(select (select cast(concat(r, '.', c, '.', '>', '.', 0) as varchar(max))
				from AOC_2024_Day16_Map
				where Symbol = 'S'
				) CurrentPoints
				,
				(select string_agg(cast('' as varchar(max)), ',')
					from AOC_2024_Day16_Map
				) Costs
				, 0 Steps
		union all
		select n.CurrentPoints, n.Costs, Steps + 1
		from rec r
			cross apply fn_AOC_2024_Day16_Step(CurrentPoints, Costs) n
		where r.CurrentPoints is not null
	)
select *
into #Costs
from rec
where CurrentPoints is null
option (maxrecursion 32767)

declare @Answer1 bigint
select @Answer1 = cast([value] as bigint)
from #Costs
	cross apply string_split(Costs, ',', 1)
	inner join AOC_2024_Day16_Map on ID = ordinal
where CurrentPoints is null
	and Symbol = 'E'

select @Answer1 Answer1

;with rec as
	(select cast((select ID i, '>' d, 0 o, concat(',', ID, ',') t, 1 a
					from AOC_2024_Day16_Map
					where Symbol = 'S'
					for json path
				) as varchar(max)) Trips, cast(',' as varchar(max)) Costs, 0 Steps, 1 HasActiveTrips
		union all
		select n.Trips, c.Costs, Steps + 1, n.HasActiveTrips
		from rec r
			cross apply fn_AOC_2024_Day16_Step2(Trips, Costs, @Answer1) n
			cross apply fn_AOC_2024_Day16_ConsolidateCost(n.Costs) c
		where r.HasActiveTrips  = 1
	)
select top 1 *
into #Routes
from rec
order by Steps desc
option (maxrecursion 32767)

select count(distinct p.[value]) Answer2
from #Routes
	cross apply openjson(Trips) t
	cross apply string_split(json_value([value], '$.t'), ',') p
where p.[value] != ''